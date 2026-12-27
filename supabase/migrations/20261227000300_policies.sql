-- Start from nothing, then grant exactly what the app uses.
revoke all on all tables in schema public from public, anon, authenticated;
revoke execute on all functions in schema public from public, anon, authenticated;

do $$
declare t text;
begin
  for t in select tablename from pg_tables where schemaname = 'public' loop
    execute format('alter table public.%I enable row level security', t);
    execute format('grant select on public.%I to authenticated', t);
  end loop;
end $$;

grant execute on function
  public.my_role(uuid), public.can_write(uuid), public.is_manager(uuid),
  public.can_edit_expense(uuid), public.shares_group(uuid),
  public.create_group(text, text, text), public.create_invite(uuid, public.group_role),
  public.accept_invite(text), public.set_member_role(uuid, uuid, public.group_role),
  public.remove_member(uuid, uuid),
  public.save_expense(uuid, uuid, text, text, bigint, text, uuid, date, public.split_mode, text, jsonb),
  public.delete_expense(uuid), public.record_settlement(uuid, uuid, uuid, bigint),
  public.decide_settlement(uuid, boolean)
to authenticated;

-- Only the get-rate Edge Function writes rates.
grant select, insert, update on public.exchange_rates to service_role;

create policy "read" on public.currencies for select to authenticated using (true);
create policy "read" on public.categories for select to authenticated using (true);
create policy "read" on public.exchange_rates for select to authenticated using (true);

grant update (full_name, color) on public.profiles to authenticated;
create policy "read self and co-members" on public.profiles for select to authenticated
  using (id = (select auth.uid()) or public.shares_group(id));
create policy "update self" on public.profiles for update to authenticated
  using (id = (select auth.uid())) with check (id = (select auth.uid()));

grant update (name, icon), delete on public.groups to authenticated;
create policy "members read" on public.groups for select to authenticated
  using (public.my_role(id) is not null);
create policy "managers update" on public.groups for update to authenticated
  using (public.is_manager(id)) with check (public.is_manager(id));
create policy "owner deletes" on public.groups for delete to authenticated
  using (public.my_role(id) = 'owner');

create policy "members read" on public.group_members for select to authenticated
  using (public.my_role(group_id) is not null);

grant delete on public.group_invites to authenticated;
create policy "managers read" on public.group_invites for select to authenticated
  using (public.is_manager(group_id));
create policy "managers revoke" on public.group_invites for delete to authenticated
  using (public.is_manager(group_id));

grant insert, update, delete on public.group_budgets to authenticated;
create policy "members read" on public.group_budgets for select to authenticated
  using (public.my_role(group_id) is not null);
create policy "managers insert" on public.group_budgets for insert to authenticated
  with check (public.is_manager(group_id));
create policy "managers update" on public.group_budgets for update to authenticated
  using (public.is_manager(group_id)) with check (public.is_manager(group_id));
create policy "managers delete" on public.group_budgets for delete to authenticated
  using (public.is_manager(group_id));

-- Expenses, splits and settlements are written only through RPCs.
create policy "members read" on public.expenses for select to authenticated
  using (public.my_role(group_id) is not null);
create policy "members read" on public.settlements for select to authenticated
  using (public.my_role(group_id) is not null);

-- Child tables reuse the parent's policy: the subquery only sees readable expenses.
create policy "members read" on public.expense_splits for select to authenticated
  using (exists (select 1 from public.expenses e where e.id = expense_id));

grant insert (expense_id, path), delete on public.expense_receipts to authenticated;
create policy "members read" on public.expense_receipts for select to authenticated
  using (exists (select 1 from public.expenses e where e.id = expense_id));
create policy "editors insert" on public.expense_receipts for insert to authenticated
  with check (public.can_edit_expense(expense_id)
    and path like (select e.group_id || '/' || e.id || '/%' from public.expenses e where e.id = expense_id));
create policy "editors delete" on public.expense_receipts for delete to authenticated
  using (public.can_edit_expense(expense_id));

grant insert (expense_id, body), delete on public.expense_comments to authenticated;
create policy "members read" on public.expense_comments for select to authenticated
  using (exists (select 1 from public.expenses e where e.id = expense_id));
create policy "writers comment" on public.expense_comments for insert to authenticated
  with check (user_id = (select auth.uid())
    and exists (select 1 from public.expenses e where e.id = expense_id and public.can_write(e.group_id)));
create policy "author or manager deletes" on public.expense_comments for delete to authenticated
  using (exists (select 1 from public.expenses e where e.id = expense_id
    and (user_id = (select auth.uid()) or public.is_manager(e.group_id))));

grant insert (label, iban), delete on public.payment_methods to authenticated;
create policy "co-members read" on public.payment_methods for select to authenticated
  using (user_id = (select auth.uid()) or public.shares_group(user_id));
create policy "own insert" on public.payment_methods for insert to authenticated
  with check (user_id = (select auth.uid()));
create policy "own delete" on public.payment_methods for delete to authenticated
  using (user_id = (select auth.uid()));

grant update (read_at) on public.notifications to authenticated;
create policy "own read" on public.notifications for select to authenticated
  using (user_id = (select auth.uid()));
create policy "own update" on public.notifications for update to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

create policy "members read" on public.activity_log for select to authenticated
  using (public.my_role(group_id) is not null);

-- Receipt photos live at {group_id}/{expense_id}/{file} in a private bucket.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('receipts', 'receipts', false, 5242880, array['image/jpeg', 'image/png', 'image/webp', 'image/heic']);

create policy "receipts: members read" on storage.objects for select to authenticated
  using (bucket_id = 'receipts' and exists (
    select 1 from public.expenses e where e.group_id::text = split_part(name, '/', 1) and e.id::text = split_part(name, '/', 2)));
create policy "receipts: editors insert" on storage.objects for insert to authenticated
  with check (bucket_id = 'receipts' and exists (
    select 1 from public.expenses e where e.group_id::text = split_part(name, '/', 1) and e.id::text = split_part(name, '/', 2)
      and public.can_edit_expense(e.id)));
create policy "receipts: editors delete" on storage.objects for delete to authenticated
  using (bucket_id = 'receipts' and exists (
    select 1 from public.expenses e where e.group_id::text = split_part(name, '/', 1) and e.id::text = split_part(name, '/', 2)
      and public.can_edit_expense(e.id)));

alter publication supabase_realtime add table
  public.expenses, public.settlements, public.group_members, public.notifications;
