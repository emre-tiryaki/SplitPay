-- Role lookups used by policies and RPCs. They bypass RLS on group_members on purpose:
-- a policy on group_members that queried the table directly would recurse.
create function public.my_role(p_group uuid) returns public.group_role
language sql stable security definer set search_path = '' as $$
  select role from public.group_members
  where group_id = p_group and user_id = auth.uid() and left_at is null
$$;

create function public.can_write(p_group uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select coalesce(public.my_role(p_group) <> 'viewer', false)
$$;

create function public.is_manager(p_group uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select coalesce(public.my_role(p_group) in ('owner', 'admin'), false)
$$;

create function public.can_edit_expense(p_expense uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.expenses e
    where e.id = p_expense
      and (public.is_manager(e.group_id)
           or (e.created_by = auth.uid() and public.can_write(e.group_id)))
  )
$$;

-- Former members stay visible: their names are needed to read old expenses.
create function public.shares_group(p_user uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.group_members mine
    join public.group_members theirs using (group_id)
    where mine.user_id = auth.uid() and mine.left_at is null and theirs.user_id = p_user
  )
$$;

create function public.is_active_member(p_group uuid, p_user uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.group_members
    where group_id = p_group and user_id = p_user and left_at is null
  )
$$;

-- Largest-remainder distribution. Mirrors allocate() in lib/domain/split.dart;
-- ties go to the earlier position.
create function public.allocate(p_total bigint, p_weights bigint[]) returns bigint[]
language sql immutable set search_path = '' as $$
  with w as (
    select weight::numeric, pos, sum(weight) over () as total_weight
    from unnest(p_weights) with ordinality as u (weight, pos)
  ), parts as (
    select pos,
           div(p_total * weight, total_weight) as share,
           mod(p_total * weight, total_weight) as remainder
    from w
  ), ranked as (
    select pos, share, row_number() over (order by remainder desc, pos) as rank,
           p_total - sum(share) over () as left_over
    from parts
  )
  select array_agg((share + case when rank <= left_over then 1 else 0 end)::bigint order by pos)
  from ranked
$$;

-- Internal, not callable by clients.
create function public.net_balance(p_group uuid, p_user uuid) returns bigint
language sql stable security definer set search_path = '' as $$
  select (
    coalesce((select sum(base_amount_minor) from public.expenses
              where group_id = p_group and paid_by = p_user), 0)
    - coalesce((select sum(s.base_share_minor) from public.expense_splits s
                join public.expenses e on e.id = s.expense_id
                where e.group_id = p_group and s.user_id = p_user), 0)
    + coalesce((select sum(case when from_user = p_user then amount_minor else -amount_minor end)
                from public.settlements
                where group_id = p_group and status = 'confirmed' and p_user in (from_user, to_user)), 0)
  )::bigint
$$;

create function public.log_event(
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
    and m.user_id = any (p_notify) and m.user_id <> auth.uid();
end $$;

create function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profiles (id, full_name, color)
  values (
    new.id,
    left(coalesce(nullif(btrim(new.raw_user_meta_data ->> 'full_name'), ''), split_part(new.email, '@', 1), 'Üye'), 60),
    abs(hashtext(new.id::text)::bigint) % 8
  );
  return new;
end $$;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

create function public.create_group(p_name text, p_icon text, p_currency text) returns uuid
language plpgsql security definer set search_path = '' as $$
declare v_id uuid;
begin
  if auth.uid() is null then raise exception 'not_allowed'; end if;
  insert into public.groups (name, icon, currency, created_by)
  values (btrim(p_name), p_icon, p_currency, auth.uid()) returning id into v_id;
  insert into public.group_members (group_id, user_id, role) values (v_id, auth.uid(), 'owner');
  perform public.log_event(v_id, 'group_created', btrim(p_name), null, null, '{}');
  return v_id;
end $$;

create function public.create_invite(p_group uuid, p_role public.group_role) returns text
language plpgsql security definer set search_path = '' as $$
declare v_code text;
begin
  if not public.is_manager(p_group) then raise exception 'not_allowed'; end if;
  v_code := upper(left(replace(gen_random_uuid()::text, '-', ''), 8));
  insert into public.group_invites (code, group_id, role, created_by, expires_at)
  values (v_code, p_group, p_role, auth.uid(), now() + interval '7 days');
  return v_code;
end $$;

create function public.accept_invite(p_code text) returns uuid
language plpgsql security definer set search_path = '' as $$
declare v_invite public.group_invites;
begin
  if auth.uid() is null then raise exception 'not_allowed'; end if;
  select * into v_invite from public.group_invites
  where code = upper(btrim(p_code)) and expires_at > now();
  if not found then raise exception 'invite_invalid'; end if;

  if public.is_active_member(v_invite.group_id, auth.uid()) then
    return v_invite.group_id;
  end if;

  insert into public.group_members (group_id, user_id, role)
  values (v_invite.group_id, auth.uid(), v_invite.role)
  on conflict (group_id, user_id)
  do update set left_at = null, role = excluded.role, joined_at = now();

  perform public.log_event(v_invite.group_id, 'member_joined', '', null, null,
    array(select user_id from public.group_members where group_id = v_invite.group_id));
  return v_invite.group_id;
end $$;

create function public.set_member_role(p_group uuid, p_user uuid, p_role public.group_role) returns void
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

  if v_mine is null or v_theirs is null or p_user = auth.uid() then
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

create function public.remove_member(p_group uuid, p_user uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare
  v_mine public.group_role;
  v_theirs public.group_role;
begin
  perform 1 from public.groups where id = p_group for update;
  v_mine := public.my_role(p_group);
  select role into v_theirs from public.group_members
  where group_id = p_group and user_id = p_user and left_at is null;

  if v_mine is null or v_theirs is null then raise exception 'not_allowed'; end if;
  if v_theirs = 'owner' then raise exception 'owner_cannot_leave'; end if;
  if p_user <> auth.uid()
     and not (v_mine = 'owner' or (v_mine = 'admin' and v_theirs <> 'admin')) then
    raise exception 'not_allowed';
  end if;
  if public.net_balance(p_group, p_user) <> 0 then raise exception 'balance_not_zero'; end if;
  if exists (select 1 from public.settlements
             where group_id = p_group and status = 'pending' and p_user in (from_user, to_user)) then
    raise exception 'settlement_pending';
  end if;

  perform public.log_event(p_group, 'member_left',
    (select full_name from public.profiles where id = p_user), null, null, array[p_user]);
  update public.group_members set left_at = now() where group_id = p_group and user_id = p_user;
end $$;

-- Creates (p_id null) or replaces an expense with its splits in one transaction.
-- p_splits: [{"user_id": uuid, "weight": n, "share_minor": n}]
create function public.save_expense(
  p_id uuid, p_group uuid, p_title text, p_category text, p_amount bigint, p_currency text,
  p_paid_by uuid, p_spent_on date, p_mode public.split_mode, p_note text, p_splits jsonb
) returns uuid
language plpgsql security definer set search_path = '' as $$
declare
  v_id uuid := p_id;
  v_group_currency text;
  v_rate numeric := 1;
  v_base bigint;
  v_users uuid[];
  v_weights bigint[];
  v_shares bigint[];
  v_base_shares bigint[];
  v_old public.expenses;
begin
  -- Shared lock: a member cannot be removed while an expense that involves them is saved.
  select currency into v_group_currency from public.groups where id = p_group for share;

  if not public.can_write(p_group) then raise exception 'not_allowed'; end if;
  if p_id is not null then
    select * into v_old from public.expenses where id = p_id and group_id = p_group for update;
    if not found or not public.can_edit_expense(p_id) then raise exception 'not_allowed'; end if;
  end if;
  -- One day of slack: the device may be ahead of the server's UTC date.
  if p_spent_on > current_date + 1 then raise exception 'date_in_future'; end if;

  select array_agg((s ->> 'user_id')::uuid order by pos),
         array_agg((s ->> 'weight')::bigint order by pos),
         array_agg((s ->> 'share_minor')::bigint order by pos)
  into v_users, v_weights, v_shares
  from jsonb_array_elements(p_splits) with ordinality as x (s, pos);

  if v_users is null
     or exists (select 1 from unnest(v_shares) as share where share is null or share < 0)
     or (select sum(share) from unnest(v_shares) as share) <> p_amount then
    raise exception 'split_mismatch';
  end if;
  -- Someone who already left may stay on an expense that is being edited, but cannot be added.
  if exists (
    select 1 from unnest(v_users || p_paid_by) as u (id)
    where not public.is_active_member(p_group, u.id)
      and not (p_id is not null and (
        u.id = v_old.paid_by
        or exists (select 1 from public.expense_splits where expense_id = p_id and user_id = u.id)))
  ) then
    raise exception 'not_a_member';
  end if;
  -- Changing amounts would silently reopen the balance of someone who left with zero.
  if p_id is not null and exists (
    select 1 from public.group_members m
    where m.group_id = p_group and m.left_at is not null
      and (m.user_id = v_old.paid_by or m.user_id = p_paid_by or m.user_id = any (v_users)
           or exists (select 1 from public.expense_splits where expense_id = p_id and user_id = m.user_id))
  ) then
    raise exception 'member_left';
  end if;

  if p_currency <> v_group_currency then
    if v_old.currency = p_currency and v_old.spent_on = p_spent_on then
      v_rate := v_old.rate;
    else
      select rate into v_rate from public.exchange_rates
      where base = p_currency and quote = v_group_currency and rate_date = p_spent_on;
      if not found then raise exception 'rate_missing'; end if;
    end if;
  end if;

  v_base := round(p_amount * v_rate);
  if v_base < 1 then raise exception 'split_mismatch'; end if;
  v_base_shares := public.allocate(v_base, v_shares);

  if p_id is null then
    insert into public.expenses (group_id, title, category_id, amount_minor, currency, rate,
      base_amount_minor, split_mode, note, spent_on, paid_by, created_by)
    values (p_group, btrim(p_title), p_category, p_amount, p_currency, v_rate,
      v_base, p_mode, btrim(p_note), p_spent_on, p_paid_by, auth.uid())
    returning id into v_id;
  else
    update public.expenses set title = btrim(p_title), category_id = p_category, amount_minor = p_amount,
      currency = p_currency, rate = v_rate, base_amount_minor = v_base, split_mode = p_mode,
      note = btrim(p_note), spent_on = p_spent_on, paid_by = p_paid_by, updated_at = now()
    where id = p_id;
    delete from public.expense_splits where expense_id = p_id;
  end if;

  insert into public.expense_splits (expense_id, user_id, weight, share_minor, base_share_minor)
  select v_id, u, w, s, b from unnest(v_users, v_weights, v_shares, v_base_shares) as x (u, w, s, b);

  perform public.log_event(p_group,
    case when p_id is null then 'expense_added' else 'expense_updated' end::public.event_kind,
    btrim(p_title), p_amount, p_currency, v_users || p_paid_by);
  return v_id;
end $$;

create function public.delete_expense(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare v_old public.expenses;
begin
  select * into v_old from public.expenses where id = p_id;
  if not found or not public.can_edit_expense(p_id) then raise exception 'not_allowed'; end if;
  perform 1 from public.groups where id = v_old.group_id for share;
  if exists (
    select 1 from public.group_members m
    where m.group_id = v_old.group_id and m.left_at is not null
      and (m.user_id = v_old.paid_by
           or exists (select 1 from public.expense_splits where expense_id = p_id and user_id = m.user_id))
  ) then
    raise exception 'member_left';
  end if;
  perform public.log_event(v_old.group_id, 'expense_deleted', v_old.title, v_old.amount_minor, v_old.currency,
    array(select user_id from public.expense_splits where expense_id = p_id) || v_old.paid_by);
  delete from public.expenses where id = p_id;
end $$;

create function public.record_settlement(p_group uuid, p_from uuid, p_to uuid, p_amount bigint) returns uuid
language plpgsql security definer set search_path = '' as $$
declare
  v_id uuid;
  v_currency text;
  v_confirmed boolean := auth.uid() = p_to;
begin
  select currency into v_currency from public.groups where id = p_group for share;
  if not public.can_write(p_group) or auth.uid() not in (p_from, p_to) then raise exception 'not_allowed'; end if;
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
    '', p_amount, v_currency, array[p_from, p_to]);
  return v_id;
end $$;

create function public.decide_settlement(p_id uuid, p_accept boolean) returns void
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
    '', v_row.amount_minor, (select currency from public.groups where id = v_row.group_id), array[v_row.from_user]);
end $$;

create function public.on_comment_added() returns trigger
language plpgsql security definer set search_path = '' as $$
declare v_expense public.expenses;
begin
  select * into v_expense from public.expenses where id = new.expense_id;
  perform public.log_event(v_expense.group_id, 'comment_added', v_expense.title, null, null,
    array(select user_id from public.expense_comments where expense_id = new.expense_id)
      || v_expense.paid_by || v_expense.created_by);
  return null;
end $$;
create trigger expense_comments_notify after insert on public.expense_comments
  for each row execute function public.on_comment_added();
