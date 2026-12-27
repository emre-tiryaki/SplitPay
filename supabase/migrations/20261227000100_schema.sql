create type public.group_role as enum ('owner', 'admin', 'member', 'viewer');
create type public.split_mode as enum ('equal', 'exact', 'percent', 'shares');
create type public.settlement_status as enum ('pending', 'confirmed', 'rejected');
create type public.event_kind as enum (
  'group_created', 'member_joined', 'member_left', 'role_changed',
  'expense_added', 'expense_updated', 'expense_deleted', 'comment_added',
  'settlement_requested', 'settlement_confirmed', 'settlement_rejected'
);

create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  full_name text not null check (char_length(btrim(full_name)) between 1 and 60),
  color smallint not null default 0 check (color between 0 and 7),
  created_at timestamptz not null default now()
);

-- Only currencies with two decimals: every amount in the app is stored in 1/100 units.
create table public.currencies (
  code char(3) primary key,
  symbol text not null,
  name text not null
);

create table public.categories (
  id text primary key,
  name text not null,
  position smallint not null
);

create table public.exchange_rates (
  base char(3) not null references public.currencies,
  quote char(3) not null references public.currencies,
  rate_date date not null,
  rate numeric(18, 8) not null check (rate > 0),
  source_date date not null,
  fetched_at timestamptz not null default now(),
  primary key (base, quote, rate_date),
  check (base <> quote)
);

create table public.groups (
  id uuid primary key default gen_random_uuid(),
  name text not null check (char_length(btrim(name)) between 1 and 40),
  icon text not null default 'group',
  currency char(3) not null references public.currencies,
  created_by uuid not null references public.profiles,
  created_at timestamptz not null default now()
);

-- Leaving sets left_at, so past expenses keep a resolvable name.
create table public.group_members (
  group_id uuid not null references public.groups on delete cascade,
  user_id uuid not null references public.profiles on delete restrict,
  role public.group_role not null default 'member',
  joined_at timestamptz not null default now(),
  left_at timestamptz,
  primary key (group_id, user_id)
);
create unique index group_members_one_owner on public.group_members (group_id) where role = 'owner';
create index group_members_user on public.group_members (user_id);

create table public.group_invites (
  code text primary key,
  group_id uuid not null references public.groups on delete cascade,
  role public.group_role not null check (role in ('member', 'viewer')),
  created_by uuid not null references public.profiles,
  expires_at timestamptz not null,
  created_at timestamptz not null default now()
);
create index group_invites_group on public.group_invites (group_id);

create table public.group_budgets (
  group_id uuid not null references public.groups on delete cascade,
  category_id text not null references public.categories,
  amount_minor bigint not null check (amount_minor between 1 and 100000000000),
  primary key (group_id, category_id)
);

create table public.expenses (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.groups on delete cascade,
  title text not null check (char_length(btrim(title)) between 1 and 80),
  category_id text not null references public.categories,
  amount_minor bigint not null check (amount_minor between 1 and 100000000000),
  currency char(3) not null references public.currencies,
  rate numeric(18, 8) not null check (rate > 0),
  base_amount_minor bigint not null check (base_amount_minor > 0),
  split_mode public.split_mode not null,
  note text not null default '' check (char_length(note) <= 500),
  spent_on date not null,
  paid_by uuid not null,
  created_by uuid not null references public.profiles,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  foreign key (group_id, paid_by) references public.group_members (group_id, user_id)
);
create index expenses_group_date on public.expenses (group_id, spent_on desc);

-- share_minor is in the expense currency, base_share_minor in the group currency.
create table public.expense_splits (
  expense_id uuid not null references public.expenses on delete cascade,
  user_id uuid not null references public.profiles,
  weight bigint not null check (weight >= 0),
  share_minor bigint not null check (share_minor >= 0),
  base_share_minor bigint not null check (base_share_minor >= 0),
  primary key (expense_id, user_id)
);

create table public.expense_receipts (
  id uuid primary key default gen_random_uuid(),
  expense_id uuid not null references public.expenses on delete cascade,
  path text not null unique,
  created_at timestamptz not null default now()
);
create index expense_receipts_expense on public.expense_receipts (expense_id);

create table public.expense_comments (
  id uuid primary key default gen_random_uuid(),
  expense_id uuid not null references public.expenses on delete cascade,
  user_id uuid not null default auth.uid() references public.profiles,
  body text not null check (char_length(btrim(body)) between 1 and 500),
  created_at timestamptz not null default now()
);
create index expense_comments_expense on public.expense_comments (expense_id, created_at);

create table public.settlements (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.groups on delete cascade,
  from_user uuid not null,
  to_user uuid not null,
  amount_minor bigint not null check (amount_minor between 1 and 100000000000),
  status public.settlement_status not null,
  created_by uuid not null references public.profiles,
  created_at timestamptz not null default now(),
  decided_at timestamptz,
  check (from_user <> to_user),
  foreign key (group_id, from_user) references public.group_members (group_id, user_id),
  foreign key (group_id, to_user) references public.group_members (group_id, user_id)
);
create index settlements_group on public.settlements (group_id, created_at desc);

create table public.payment_methods (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references public.profiles on delete cascade,
  label text not null check (char_length(btrim(label)) between 1 and 40),
  iban text not null check (iban ~ '^TR[0-9]{24}$'),
  created_at timestamptz not null default now()
);
create index payment_methods_user on public.payment_methods (user_id);

create table public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles on delete cascade,
  group_id uuid not null references public.groups on delete cascade,
  actor_id uuid not null references public.profiles,
  kind public.event_kind not null,
  subject text not null default '',
  amount_minor bigint,
  currency char(3),
  read_at timestamptz,
  created_at timestamptz not null default now()
);
create index notifications_user on public.notifications (user_id, created_at desc);

create table public.activity_log (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.groups on delete cascade,
  actor_id uuid not null references public.profiles,
  kind public.event_kind not null,
  subject text not null default '',
  amount_minor bigint,
  currency char(3),
  created_at timestamptz not null default now()
);
create index activity_log_group on public.activity_log (group_id, created_at desc);

insert into public.currencies (code, symbol, name) values
  ('TRY', '₺', 'Türk lirası'),
  ('EUR', '€', 'Euro'),
  ('USD', '$', 'ABD doları'),
  ('GBP', '£', 'İngiliz sterlini'),
  ('CHF', 'Fr', 'İsviçre frangı');

insert into public.categories (id, name, position) values
  ('food', 'Yemek', 1),
  ('groceries', 'Market', 2),
  ('home', 'Ev ve kira', 3),
  ('bills', 'Faturalar', 4),
  ('transport', 'Ulaşım', 5),
  ('lodging', 'Konaklama', 6),
  ('fun', 'Eğlence', 7),
  ('other', 'Diğer', 8);
