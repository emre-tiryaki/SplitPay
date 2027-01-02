-- Runs as real database roles, so a missing policy or grant fails here.
\set ON_ERROR_STOP on
begin;
create schema test;
grant usage on schema test to public;

create function test.uid(n int) returns uuid language sql immutable as
  $$ select ('00000000-0000-4000-8000-00000000000' || n)::uuid $$;
create function test.login(n int) returns void language plpgsql as $$
begin
  perform set_config('request.jwt.claim.sub', test.uid(n)::text, true);
  perform set_config('role', 'authenticated', true);
end $$;
create function test.ok(cond boolean, label text) returns void language plpgsql as $$
begin
  if cond is not true then raise exception 'FAILED: %', label; end if;
  raise notice 'ok: %', label;
end $$;
create function test.fails(stmt text, message text, label text) returns void language plpgsql as $$
begin
  begin
    execute stmt;
  exception when others then
    if sqlerrm not like '%' || message || '%' then
      raise exception 'FAILED: % (expected "%", got "%")', label, message, sqlerrm;
    end if;
    raise notice 'ok: %', label;
    return;
  end;
  raise exception 'FAILED: % (statement succeeded)', label;
end $$;
create function test.affected(stmt text) returns bigint language plpgsql as $$
declare n bigint;
begin execute stmt; get diagnostics n = row_count; return n; end $$;
create table test.ctx (key text primary key, id uuid, code text);
grant all on test.ctx to public;
create function test.id(k text) returns uuid language sql stable as $$ select id from test.ctx where key = k $$;
create function test.expense(p_title text, p_amount bigint, p_payer int, p_shares bigint[], p_currency text default 'TRY',
  p_id uuid default null) returns uuid language sql as $$
  select public.save_expense(p_id, test.id('group'), p_title, 'food', p_amount, p_currency, test.uid(p_payer),
    '2026-12-20', 'equal', '', (select jsonb_agg(jsonb_build_object('user_id', test.uid(i::int), 'weight', 1, 'share_minor', s) order by i)
    from unnest(p_shares) with ordinality as x (s, i)))
$$;
create function test.cake(p_id uuid) returns uuid language sql as $$
  select public.save_expense(p_id, test.id('party'), 'Kek', 'food', 100, 'TRY', test.uid(1), '2026-12-20', 'equal', '',
    jsonb_build_array(jsonb_build_object('user_id', test.id('isil'), 'weight', 1, 'share_minor', 100)))
$$;

-- 1 owner, 2 admin, 3 member, 4 viewer, 5 outsider
insert into auth.users (id, email, raw_user_meta_data)
select test.uid(n), 'user' || n || '@example.com', jsonb_build_object('full_name', 'User ' || n) from generate_series(1, 5) n;
select test.ok((select count(*) from public.profiles) = 5, 'sign-up creates a profile');

select test.ok(public.allocate(10000, '{1,1,1}') = '{3334,3333,3333}', 'allocate gives leftovers to earlier positions');
select test.ok(public.allocate(100, '{1,2,4}') = '{14,29,57}', 'allocate uses the largest remainders');
select test.ok(public.allocate(5, '{0,1}') = '{0,5}', 'allocate keeps zero weights at zero');
select test.ok(public.allocate(100000000000, '{99999999999,1}') = '{99999999999,1}', 'allocate does not overflow');

select test.login(1);
insert into test.ctx (key, id) values ('group', public.create_group('Kaş', 'beach', 'TRY'));
insert into test.ctx (key, code) values ('member', public.create_invite(test.id('group'), 'member')),
  ('viewer', public.create_invite(test.id('group'), 'viewer'));
select test.fails($$select public.create_invite(test.id('group'), 'admin')$$, 'check', 'invites cannot grant admin');

select test.login(2); select public.accept_invite((select lower(code) from test.ctx where key = 'member'));
select test.login(3); select public.accept_invite((select code from test.ctx where key = 'member'));
select test.login(4); select public.accept_invite((select code from test.ctx where key = 'viewer'));
select test.login(5); select test.fails($$select public.accept_invite('NOPE')$$, 'invite_invalid', 'unknown code is rejected');
select test.login(1); select public.set_member_role(test.id('group'), test.uid(2), 'admin');
select test.ok((select count(*) from public.group_members) = 4, 'members joined');

-- Expenses
select test.login(3);
insert into test.ctx (key, id) values ('dinner', test.expense('Akşam yemeği', 10000, 3, '{3334,3333,3333}'));
select test.ok((select sum(base_share_minor) = 10000 from public.expense_splits), 'no cent is lost');
select test.fails($$select test.expense('x', 10000, 3, '{3333,3333,3333}')$$, 'split_mismatch', 'shares must add up');
select test.fails($$select test.expense('x', 300, 5, '{100,100,100}')$$, 'not_a_member', 'payer must be a member');
select test.fails($$select test.expense('x', 300, 3, '{100,100,100}', 'EUR')$$, 'rate_missing', 'foreign expense needs a rate');
select test.fails($$select public.save_expense(null, test.id('group'), 'x', 'food', 100, 'TRY', test.uid(3), current_date + 2, 'equal', '',
  jsonb_build_array(jsonb_build_object('user_id', test.uid(3), 'weight', 1, 'share_minor', 100)))$$, 'date_in_future', 'expenses cannot be in the future');
select test.fails($$insert into public.exchange_rates values ('EUR','TRY','2026-12-20',1,'2026-12-20')$$,
  'permission denied', 'clients cannot write rates');
select test.fails($$update public.expenses set amount_minor = 1$$, 'permission denied', 'expenses cannot be updated directly');
select test.fails($$insert into public.settlements (group_id, from_user, to_user, amount_minor, status, created_by)
  values (test.id('group'), test.uid(1), test.uid(3), 1, 'confirmed', test.uid(3))$$, 'permission denied', 'settlements cannot be forged');

reset role;
set local role service_role;
insert into public.exchange_rates values ('EUR', 'TRY', '2026-12-20', 50.12345, '2026-12-19');
select test.login(1);
insert into test.ctx (key, id) values ('hotel', test.expense('Otel', 1000, 1, '{334,333,333}', 'EUR'));
select test.ok((select base_amount_minor = 50123 and rate = 50.12345 from public.expenses where id = test.id('hotel')),
  'foreign expense is converted with the stored rate');
select test.ok((select sum(base_share_minor) = 50123 from public.expense_splits where expense_id = test.id('hotel')),
  'converted shares add up');
reset role;
update public.exchange_rates set rate = 99;
select test.login(1);
select test.expense('Otel', 2000, 1, '{668,666,666}', 'EUR', test.id('hotel'));
select test.ok((select base_amount_minor = 100247 from public.expenses where id = test.id('hotel')), 'editing keeps the frozen rate');

-- Who may change what
select test.login(3);
select test.fails($$select public.delete_expense(test.id('hotel'))$$, 'not_allowed', 'member cannot delete someone else''s expense');
select test.fails($$select test.expense('x', 300, 3, '{100,100,100}', 'TRY', test.id('hotel'))$$, 'not_allowed',
  'member cannot edit someone else''s expense');
select test.fails($$select public.create_invite(test.id('group'), 'member')$$, 'not_allowed', 'member cannot invite');
select test.fails($$select public.set_member_role(test.id('group'), test.uid(4), 'member')$$, 'not_allowed', 'member cannot change roles');
select test.fails($$insert into public.group_budgets values (test.id('group'), 'food', 100)$$, 'row-level security', 'member cannot set budgets');
select test.ok(test.affected($$update public.groups set name = 'x'$$) = 0, 'member cannot rename the group');
select test.ok(test.affected($$delete from public.groups$$) = 0, 'member cannot delete the group');
select test.ok((select count(*) from public.group_invites) = 0, 'member cannot read invite codes');
insert into public.expense_comments (expense_id, body) values (test.id('hotel'), 'Teşekkürler');
insert into storage.objects (bucket_id, name) values ('receipts', test.id('group') || '/' || test.id('dinner') || '/a.jpg');
insert into public.expense_receipts (expense_id, path) values (test.id('dinner'), test.id('group') || '/' || test.id('dinner') || '/a.jpg');
select test.fails($$insert into storage.objects (bucket_id, name) values ('receipts', test.id('group') || '/' || test.id('hotel') || '/a.jpg')$$,
  'row-level security', 'member cannot upload to someone else''s expense');
select test.fails($$insert into public.expense_receipts (expense_id, path) values (test.id('dinner'), 'elsewhere/a.jpg')$$,
  'row-level security', 'receipt path must match its expense');

select test.login(4);
select test.ok((select count(*) from public.expenses) = 2, 'viewer can read');
select test.fails($$select test.expense('x', 300, 4, '{100,100,100}')$$, 'not_allowed', 'viewer cannot add expenses');
select test.fails($$insert into public.expense_comments (expense_id, body) values (test.id('hotel'), 'x')$$, 'row-level security', 'viewer cannot comment');
select test.fails($$select public.record_settlement(test.id('group'), test.uid(4), test.uid(1), 100)$$, 'not_allowed', 'viewer cannot settle');

select test.login(5);
select test.ok((select count(*) from public.groups) + (select count(*) from public.expenses) + (select count(*) from public.expense_splits)
  + (select count(*) from public.group_members) + (select count(*) from public.activity_log) + (select count(*) from storage.objects)
  + (select count(*) from public.expense_comments) + (select count(*) from public.expense_receipts) = 0, 'outsider sees nothing');
select test.ok((select count(*) from public.profiles) = 1, 'outsider sees only their own profile');
select test.fails($$select test.expense('x', 300, 5, '{100,100,100}')$$, 'not_allowed', 'outsider cannot write');

select test.login(2);
select test.fails($$select public.set_member_role(test.id('group'), test.uid(3), 'admin')$$, 'not_allowed', 'admin cannot appoint admins');
select test.fails($$select public.set_member_role(test.id('group'), test.uid(1), 'member')$$, 'not_allowed', 'admin cannot demote the owner');
select public.set_member_role(test.id('group'), test.uid(4), 'member');
select public.set_member_role(test.id('group'), test.uid(4), 'viewer');
insert into public.group_budgets values (test.id('group'), 'food', 500000);
select test.fails($$update public.groups set currency = 'EUR'$$, 'permission denied', 'group currency is fixed');
select test.ok(test.affected($$update public.groups set name = 'Kaş 2026'$$) = 1, 'admin can rename the group');
select test.ok(test.affected($$delete from public.groups$$) = 0, 'admin cannot delete the group');

-- Settlements: dinner puts 1 and 2 in debt to 3
select test.fails($$select public.record_settlement(test.id('group'), test.uid(1), test.uid(3), 100)$$, 'not_allowed', 'third parties cannot settle');
select test.fails($$select public.remove_member(test.id('group'), test.uid(3))$$, 'balance_not_zero', 'cannot leave with a balance');
select test.login(1); select public.delete_expense(test.id('hotel'));
select test.login(2);
insert into test.ctx (key, id) values ('pay', public.record_settlement(test.id('group'), test.uid(2), test.uid(3), 3333));
select test.ok((select status from public.settlements where id = test.id('pay')) = 'pending', 'payer''s record waits for approval');
select test.fails($$select public.decide_settlement(test.id('pay'), true)$$, 'not_allowed', 'payer cannot approve their own payment');
reset role;
select test.ok(public.net_balance(test.id('group'), test.uid(2)) = -3333, 'pending payment does not change balances');
select test.login(3);
select public.decide_settlement(test.id('pay'), true);
select test.fails($$select public.decide_settlement(test.id('pay'), false)$$, 'already_decided', 'a decision is final');
reset role;
select test.ok(public.net_balance(test.id('group'), test.uid(2)) = 0, 'confirmed payment closes the debt');
select test.ok((select sum(public.net_balance(test.id('group'), test.uid(n))) = 0 from generate_series(1, 4) n), 'balances sum to zero');

select test.login(2);
insert into test.ctx (key, id) values ('extra', public.record_settlement(test.id('group'), test.uid(2), test.uid(3), 100));
select test.fails($$select public.remove_member(test.id('group'), test.uid(2))$$, 'settlement_pending', 'cannot leave with a pending payment');
select test.login(3); select public.decide_settlement(test.id('extra'), false);
select test.login(2); select public.remove_member(test.id('group'), test.uid(2));
select test.ok((select count(*) from public.expenses) = 0, 'former member loses access');
select test.login(3);
select test.fails($$select public.delete_expense(test.id('dinner'))$$, 'member_left', 'cannot reopen a former member''s balance');
select test.login(1);
select test.fails($$select public.remove_member(test.id('group'), test.uid(1))$$, 'owner_cannot_leave', 'owner must hand over first');
select public.set_member_role(test.id('group'), test.uid(3), 'owner');
select test.ok(public.my_role(test.id('group')) = 'admin', 'ownership transfer demotes the old owner');

-- Notifications and personal data
select test.ok((select count(*) from public.notifications where user_id <> test.uid(1)) = 0, 'notifications are private');
select test.ok((select count(*) from public.notifications) > 0, 'events create notifications');
select test.fails($$update public.notifications set subject = 'x'$$, 'permission denied', 'only read_at can change');
insert into public.payment_methods (label, iban) values ('Hesabım', 'TR000000000000000000000000');
select test.fails($$insert into public.payment_methods (label, iban) values ('x', 'DE00')$$, 'check', 'iban shape is validated');
select test.login(3); select test.ok((select count(*) from public.payment_methods) = 1, 'co-members can read an IBAN');
select test.login(5); select test.ok((select count(*) from public.payment_methods) = 0, 'outsiders cannot read an IBAN');
select test.fails($$select public.net_balance(test.id('group'), test.uid(1))$$, 'permission denied', 'internal functions are not exposed');
select test.fails($$select public.log_event(test.id('group'), 'member_joined', '', null, null, '{}')$$, 'permission denied', 'events cannot be forged');

-- Guests: 1 owns the group, 3 is a member, 4 a viewer
reset role;
select test.login(1);
insert into test.ctx (key, id) values ('party', public.create_group('Parti', 'party', 'TRY', '{" Ali ",Veli}'));
insert into test.ctx (key, code) values ('party-member', public.create_invite(test.id('party'), 'member')),
  ('party-viewer', public.create_invite(test.id('party'), 'viewer'));
select test.fails($$select public.create_group('x', 'party', 'TRY', '{Ece,ece}')$$, 'name_taken', 'guest names are unique in a group');
select test.login(3); select public.accept_invite((select code from test.ctx where key = 'party-member'));
select test.login(4); select public.accept_invite((select code from test.ctx where key = 'party-viewer'));
select test.fails($$select public.add_guest(test.id('party'), 'x')$$, 'not_allowed', 'viewer cannot add guests');
select test.login(5); select test.fails($$select public.add_guest(test.id('party'), 'x')$$, 'not_allowed', 'outsider cannot add guests');
select test.login(3);
insert into test.ctx (key, id) values ('zoe', public.add_guest(test.id('party'), 'Zoe'));
insert into test.ctx (key, id) select lower(full_name), id from public.profiles where full_name in ('Ali', 'Veli');
select test.fails($$select public.add_guest(test.id('party'), ' ALI ')$$, 'name_taken', 'an active name cannot be added twice');
select test.fails($$select public.create_group('x', 'party', 'TRY', '{Işıl,IŞIL}')$$, 'name_taken', 'dotless i matches its capital');
select test.fails($$select public.create_group('x', 'party', 'TRY', '{İpek,ipek}')$$, 'name_taken', 'dotted i matches its capital');
select test.fails($$select public.add_guest(test.id('party'), ' ')$$, 'check', 'a guest needs a name');
select test.fails($$select public.rename_guest(test.id('party'), test.id('ali'), 'x')$$, 'not_allowed', 'member cannot rename guests');
select test.fails($$select public.record_settlement(test.id('party'), test.uid(1), test.id('ali'), 100)$$, 'not_allowed',
  'nobody can claim that another account paid a guest');
-- Ali paid 300 for Ali, 1 and 3
select public.save_expense(null, test.id('party'), 'Pasta', 'food', 300, 'TRY', test.id('ali'), '2026-12-20', 'equal', '',
  jsonb_build_array(
    jsonb_build_object('user_id', test.id('ali'), 'weight', 1, 'share_minor', 100),
    jsonb_build_object('user_id', test.uid(1), 'weight', 1, 'share_minor', 100),
    jsonb_build_object('user_id', test.uid(3), 'weight', 1, 'share_minor', 100)));
select public.record_settlement(test.id('party'), test.uid(3), test.id('ali'), 100);
select public.record_settlement(test.id('party'), test.id('veli'), test.id('zoe'), 50);
select test.ok((select count(*) = 2 from public.settlements where group_id = test.id('party') and status = 'confirmed'),
  'a payment to a guest counts at once');
insert into test.ctx (key, id) values ('guest-pay', public.record_settlement(test.id('party'), test.id('veli'), test.uid(1), 50));
select test.ok((select status = 'pending' from public.settlements where id = test.id('guest-pay')), 'a guest''s payment still needs the receiver');
select test.fails($$select public.decide_settlement(test.id('guest-pay'), true)$$, 'not_allowed', 'the recorder cannot approve it');
select test.login(1);
select test.ok((select count(*) = 1 from public.notifications where subject = 'Veli → User 1'), 'a guest''s payment names both sides');
select public.decide_settlement(test.id('guest-pay'), false);
select test.fails($$select public.set_member_role(test.id('party'), test.id('ali'), 'owner')$$, 'not_allowed', 'a guest cannot own a group');
select test.fails($$select public.remove_member(test.id('party'), test.id('ali'))$$, 'balance_not_zero', 'a guest cannot be removed with a balance');
select public.rename_guest(test.id('party'), test.id('ali'), 'Ali K.');
select test.fails($$select public.rename_guest(test.id('party'), test.uid(3), 'x')$$, 'not_allowed', 'people with an account cannot be renamed');
select test.fails($$select public.rename_guest(test.id('party'), test.id('veli'), 'ali k.')$$, 'name_taken', 'a rename cannot take a name in use');
select test.fails($$select public.insert_guest(test.id('party'), 'x')$$, 'permission denied', 'the unchecked insert is not exposed');
-- Işıl owes 1 for an old expense, pays and leaves
insert into test.ctx (key, id) values ('isil', public.add_guest(test.id('party'), 'Işıl'));
insert into test.ctx (key, id) values ('cake', test.cake(null));
select public.record_settlement(test.id('party'), test.id('isil'), test.uid(1), 100);
select public.remove_member(test.id('party'), test.id('isil'));
select test.fails($$select test.cake(test.id('cake'))$$, 'member_left', 'an expense of a guest who left is locked');
select test.ok(public.add_guest(test.id('party'), 'IŞIL') = test.id('isil'), 'a guest who left comes back as the same person');
select test.ok(test.cake(test.id('cake')) = test.id('cake'), 'their old expense can be edited again');
select test.login(3);
select test.ok((select count(*) = 1 from public.notifications where group_id = test.id('party') and kind = 'settlement_rejected'
  and subject = 'Veli → User 1'), 'the recorder learns whose payment was rejected');
reset role;
select test.ok((select count(*) from public.notifications n join public.profiles p on p.id = n.user_id where p.guest_of is not null) = 0,
  'guests get no notifications');
select test.login(1);
select test.ok(test.affected($$delete from public.groups where id = test.id('party')$$) = 1, 'a group with guests can be deleted');
reset role;
select test.ok((select count(*) from public.profiles where guest_of is not null) = 0, 'guests go with their group');
delete from auth.users where id = test.uid(5);
select test.ok(not exists (select 1 from public.profiles where id = test.uid(5)), 'deleting an account deletes its profile');

reset role;
set local role anon;
select test.fails($$select * from public.groups$$, 'permission denied', 'anon has no table access');
select test.fails($$select public.accept_invite('x')$$, 'permission denied', 'anon cannot call RPCs');
select test.fails($$select public.add_guest(gen_random_uuid(), 'x')$$, 'permission denied', 'anon cannot add guests');
reset role;
select test.ok((select count(*) from pg_tables where schemaname = 'public' and not rowsecurity) = 0, 'RLS is on for every table');
select test.ok((select count(*) from pg_tables where schemaname = 'public') = 16, 'table count matches the plan');
rollback;
