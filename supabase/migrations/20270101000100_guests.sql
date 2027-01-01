-- Guests: people in a group who have only a name, no account. A guest is a profile without an
-- auth user, so expenses, splits and settlements refer to everyone in the same way.
alter table public.profiles drop constraint profiles_id_fkey;
alter table public.profiles add column guest_of uuid references public.groups on delete cascade;
create index profiles_guest_of on public.profiles (guest_of) where guest_of is not null;

-- Replaces the cascade of the dropped foreign key.
create function public.handle_deleted_user() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  delete from public.profiles where id = old.id;
  return null;
end $$;
create trigger on_auth_user_deleted after delete on auth.users
  for each row execute function public.handle_deleted_user();

create function public.is_guest(p_user uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.profiles where id = p_user and guest_of is not null)
$$;

-- Internal: names that differ only in case, outer spaces or the Turkish dot of i are the same name.
create function public.name_key(p_name text) returns text
language sql immutable set search_path = '' as $$
  select lower(translate(btrim(p_name), 'İIı', 'iii'))
$$;

-- Internal: people without an account are told apart only by their name. Callers lock the group.
create function public.require_free_name(p_group uuid, p_name text, p_except uuid) returns void
language plpgsql stable security definer set search_path = '' as $$
begin
  if exists (
    select 1 from public.group_members m join public.profiles p on p.id = m.user_id
    where m.group_id = p_group and m.left_at is null and m.user_id is distinct from p_except
      and public.name_key(p.full_name) = public.name_key(p_name)
  ) then
    raise exception 'name_taken';
  end if;
end $$;

-- Internal: the caller has checked permissions and locked the group.
-- A guest who left comes back as the same person, otherwise their old expenses stay locked.
create function public.insert_guest(p_group uuid, p_name text) returns uuid
language plpgsql security definer set search_path = '' as $$
declare v_id uuid;
begin
  perform public.require_free_name(p_group, p_name, null);
  select m.user_id into v_id
  from public.group_members m join public.profiles p on p.id = m.user_id
  where m.group_id = p_group and m.left_at is not null and p.guest_of is not null
    and public.name_key(p.full_name) = public.name_key(p_name)
  order by m.left_at desc limit 1;
  if found then
    update public.group_members set left_at = null, joined_at = now() where group_id = p_group and user_id = v_id;
    return v_id;
  end if;
  v_id := gen_random_uuid();
  insert into public.profiles (id, full_name, color, guest_of)
  values (v_id, btrim(p_name), abs(hashtext(v_id::text)::bigint) % 8, p_group);
  insert into public.group_members (group_id, user_id, role) values (p_group, v_id, 'member');
  return v_id;
end $$;

create function public.add_guest(p_group uuid, p_name text) returns uuid
language plpgsql security definer set search_path = '' as $$
declare v_id uuid;
begin
  perform 1 from public.groups where id = p_group for update;
  if not public.can_write(p_group) then raise exception 'not_allowed'; end if;
  v_id := public.insert_guest(p_group, p_name);
  perform public.log_event(p_group, 'member_joined', btrim(p_name), null, null,
    array(select user_id from public.group_members where group_id = p_group));
  return v_id;
end $$;

create function public.rename_guest(p_group uuid, p_user uuid, p_name text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform 1 from public.groups where id = p_group for update;
  if not public.is_manager(p_group) or not public.is_active_member(p_group, p_user)
     or not public.is_guest(p_user) then
    raise exception 'not_allowed';
  end if;
  perform public.require_free_name(p_group, p_name, p_user);
  update public.profiles set full_name = btrim(p_name) where id = p_user;
end $$;

drop function public.create_group(text, text, text);
create function public.create_group(p_name text, p_icon text, p_currency text, p_guests text[] default '{}')
returns uuid
language plpgsql security definer set search_path = '' as $$
declare
  v_id uuid;
  v_guest text;
begin
  if auth.uid() is null then raise exception 'not_allowed'; end if;
  insert into public.groups (name, icon, currency, created_by)
  values (btrim(p_name), p_icon, p_currency, auth.uid()) returning id into v_id;
  insert into public.group_members (group_id, user_id, role) values (v_id, auth.uid(), 'owner');
  foreach v_guest in array p_guests loop
    perform public.insert_guest(v_id, v_guest);
  end loop;
  perform public.log_event(v_id, 'group_created', btrim(p_name), null, null, '{}');
  return v_id;
end $$;

-- As before, but nobody reads a guest's notifications.
create or replace function public.log_event(
  p_group uuid, p_kind public.event_kind, p_subject text,
  p_amount bigint, p_currency text, p_notify uuid[]
) returns void
language plpgsql security definer set search_path = '' as $$
begin
  insert into public.activity_log (group_id, actor_id, kind, subject, amount_minor, currency)
  values (p_group, auth.uid(), p_kind, p_subject, p_amount, p_currency);

  insert into public.notifications (user_id, group_id, actor_id, kind, subject, amount_minor, currency)
  select distinct m.user_id, p_group, auth.uid(), p_kind, p_subject, p_amount, p_currency
  from public.group_members m
  where m.group_id = p_group and m.left_at is null
    and m.user_id = any (p_notify) and m.user_id <> auth.uid() and not public.is_guest(m.user_id);
end $$;

-- As before, but a guest has no role to change: nobody could use it, least of all ownership.
create or replace function public.set_member_role(p_group uuid, p_user uuid, p_role public.group_role) returns void
language plpgsql security definer set search_path = '' as $$
declare
  v_mine public.group_role;
  v_theirs public.group_role;
begin
  -- Serialises concurrent role changes and ownership transfers in one group.
  perform 1 from public.groups where id = p_group for update;
  v_mine := public.my_role(p_group);
  select role into v_theirs from public.group_members
  where group_id = p_group and user_id = p_user and left_at is null;

  if v_mine is null or v_theirs is null or p_user = auth.uid() or public.is_guest(p_user) then
    raise exception 'not_allowed';
  end if;
  if v_mine <> 'owner'
     and not (v_mine = 'admin' and v_theirs in ('member', 'viewer') and p_role in ('member', 'viewer')) then
    raise exception 'not_allowed';
  end if;

  if p_role = 'owner' then
    update public.group_members set role = 'admin' where group_id = p_group and user_id = auth.uid();
  end if;
  update public.group_members set role = p_role where group_id = p_group and user_id = p_user;
  perform public.log_event(p_group, 'role_changed',
    (select full_name from public.profiles where id = p_user), null, null, array[p_user]);
end $$;

-- Internal: the actor alone does not tell who paid whom once a guest is involved.
create function public.payment_subject(p_from uuid, p_to uuid) returns text
language sql stable security definer set search_path = '' as $$
  select case when public.is_guest(p_from) or public.is_guest(p_to) then
    (select full_name from public.profiles where id = p_from) || ' → '
      || (select full_name from public.profiles where id = p_to)
  else '' end
$$;

-- Anyone who can write may record what a guest paid. A guest cannot approve, so a payment to
-- a guest counts at once. A payment to someone with an account still waits for their approval.
create or replace function public.record_settlement(p_group uuid, p_from uuid, p_to uuid, p_amount bigint) returns uuid
language plpgsql security definer set search_path = '' as $$
declare
  v_id uuid;
  v_currency text;
  v_confirmed boolean := auth.uid() = p_to or public.is_guest(p_to);
begin
  select currency into v_currency from public.groups where id = p_group for share;
  if not public.can_write(p_group)
     or (auth.uid() not in (p_from, p_to) and not public.is_guest(p_from)) then
    raise exception 'not_allowed';
  end if;
  if not public.is_active_member(p_group, p_from) or not public.is_active_member(p_group, p_to) then
    raise exception 'not_a_member';
  end if;
  insert into public.settlements (group_id, from_user, to_user, amount_minor, status, created_by, decided_at)
  values (p_group, p_from, p_to, p_amount,
    case when v_confirmed then 'confirmed' else 'pending' end::public.settlement_status,
    auth.uid(), case when v_confirmed then now() end)
  returning id into v_id;
  perform public.log_event(p_group,
    case when v_confirmed then 'settlement_confirmed' else 'settlement_requested' end::public.event_kind,
    public.payment_subject(p_from, p_to), p_amount, v_currency, array[p_from, p_to]);
  return v_id;
end $$;

-- As before, but the decision names both sides and also reaches whoever recorded the payment for a guest.
create or replace function public.decide_settlement(p_id uuid, p_accept boolean) returns void
language plpgsql security definer set search_path = '' as $$
declare v_row public.settlements;
begin
  select * into v_row from public.settlements where id = p_id for update;
  if not found or v_row.to_user <> auth.uid() or public.my_role(v_row.group_id) is null then
    raise exception 'not_allowed';
  end if;
  if v_row.status <> 'pending' then raise exception 'already_decided'; end if;
  update public.settlements
  set status = case when p_accept then 'confirmed' else 'rejected' end::public.settlement_status, decided_at = now()
  where id = p_id;
  perform public.log_event(v_row.group_id,
    case when p_accept then 'settlement_confirmed' else 'settlement_rejected' end::public.event_kind,
    public.payment_subject(v_row.from_user, v_row.to_user), v_row.amount_minor,
    (select currency from public.groups where id = v_row.group_id),
    array[v_row.from_user, v_row.created_by]);
end $$;

revoke execute on function
  public.handle_deleted_user(), public.is_guest(uuid), public.name_key(text),
  public.require_free_name(uuid, text, uuid), public.payment_subject(uuid, uuid),
  public.insert_guest(uuid, text), public.add_guest(uuid, text), public.rename_guest(uuid, uuid, text),
  public.create_group(text, text, text, text[])
from public, anon, authenticated;
grant execute on function
  public.add_guest(uuid, text), public.rename_guest(uuid, uuid, text),
  public.create_group(text, text, text, text[])
to authenticated;
