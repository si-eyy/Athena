-- =====================================================================
-- Athena BT: initial schema (Roadmap Phase 3)
--
-- Mirrors the pure-Dart engine in lib/core/engine/models.dart:
--   * money is an integer count of minor units (bigint), never numeric
--   * dates are plain calendar dates (date), no time zones
--   * every money row carries household_id, owner_id and a visibility
--
-- Visibility rule (Row Level Security), from the roadmap:
--   a row is visible if the user belongs to that household
--   AND (visibility is shared OR the user owns the row).
--
-- Run once in the Supabase SQL editor, or with `supabase db push`.
-- =====================================================================

create extension if not exists pgcrypto;

-- ---------------------------------------------------------------------
-- Retire the September prototype's tables (athena.zip schema), if present.
-- They used one-user rows (user_id, numeric amounts) and clash with the
-- names below. They are MOVED to the "legacy" schema, not deleted: the
-- API does not expose that schema, and you can drop it once you no longer
-- need the old rows:  drop schema legacy cascade;
-- A table is only moved if it has the prototype's shape (a user_id column,
-- or for profiles a "name" column), so re-running this file is safe.
-- ---------------------------------------------------------------------
create schema if not exists legacy;
revoke all on schema legacy from anon, authenticated;

do $$
declare
  t text;
  marker text;
begin
  foreach t in array array['reports', 'expenses', 'budgets', 'categories', 'profiles'] loop
    marker := case when t = 'profiles' then 'name' else 'user_id' end;
    if exists (
      select 1 from information_schema.columns
      where table_schema = 'public' and table_name = t and column_name = marker
    ) then
      if to_regclass('legacy.' || t) is not null then
        execute format('alter table public.%I rename to %I', t, t || '_' || to_char(now(), 'YYYYMMDDHH24MISS'));
        execute format('alter table public.%I set schema legacy', t || '_' || to_char(now(), 'YYYYMMDDHH24MISS'));
      else
        execute format('alter table public.%I set schema legacy', t);
      end if;
      raise notice 'moved prototype table public.% to legacy', t;
    end if;
  end loop;
end $$;

-- ---------------------------------------------------------------------
-- Types
-- ---------------------------------------------------------------------
do $$ begin
  create type public.row_visibility as enum ('private', 'shared');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.period_type as enum ('daily', 'weekly', 'monthly');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.category_kind as enum ('expense', 'income');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.alert_level as enum ('warn', 'over');
exception when duplicate_object then null; end $$;

-- ---------------------------------------------------------------------
-- Profiles (one per auth user)
-- ---------------------------------------------------------------------
create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  display_name text not null default '',
  email text,
  avatar_path text,
  -- Matches kCurrencies in lib/core/engine/money.dart.
  currency_code text not null default 'PHP'
    check (currency_code in ('PHP', 'USD', 'EUR', 'GBP', 'SGD', 'JPY', 'KRW')),
  -- ISO weekday: 1 = Monday ... 7 = Sunday (EngineData.weekStartsOn).
  week_starts_on smallint not null default 1 check (week_starts_on between 1 and 7),
  -- "Getting close" threshold in basis points (EngineData.warnBps).
  warn_bps integer not null default 7700 check (warn_bps between 1 and 10000),
  notifications_enabled boolean not null default true,
  dark_mode boolean not null default false,
  onboarding_complete boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- ---------------------------------------------------------------------
-- Households and members
-- ---------------------------------------------------------------------
create table if not exists public.households (
  id uuid primary key default gen_random_uuid(),
  name text not null default 'Our Household',
  invite_code text not null unique,
  created_by uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now()
);

create table if not exists public.household_members (
  household_id uuid not null references public.households (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  role text not null default 'member' check (role in ('owner', 'member')),
  joined_at timestamptz not null default now(),
  primary key (household_id, user_id),
  -- One household per user: the app has a single "Our spending" view.
  unique (user_id)
);

-- ---------------------------------------------------------------------
-- RLS helpers. security definer so policies on household_members do not
-- recurse into themselves.
-- ---------------------------------------------------------------------
create or replace function public.is_household_member(hid uuid)
returns boolean
language sql stable security definer set search_path = public
as $$
  select exists (
    select 1 from public.household_members m
    where m.household_id = hid and m.user_id = auth.uid()
  );
$$;

create or replace function public.my_household_id()
returns uuid
language sql stable security definer set search_path = public
as $$
  select m.household_id from public.household_members m
  where m.user_id = auth.uid()
  limit 1;
$$;

-- The one visibility rule every money table uses.
create or replace function public.can_see_row(
  hid uuid, owner uuid, vis public.row_visibility
)
returns boolean
language sql stable security definer set search_path = public
as $$
  select public.is_household_member(hid)
     and (vis = 'shared' or owner = auth.uid());
$$;

-- ---------------------------------------------------------------------
-- Categories. household_id null = a default category every household sees.
-- ---------------------------------------------------------------------
create table if not exists public.categories (
  id uuid primary key default gen_random_uuid(),
  household_id uuid references public.households (id) on delete cascade,
  -- Stable key for defaults, e.g. 'food'. Null for custom categories.
  slug text,
  kind public.category_kind not null default 'expense',
  name text not null check (length(trim(name)) > 0),
  sort_order integer not null default 0,
  created_by uuid references public.profiles (id) on delete set null,
  created_at timestamptz not null default now()
);

create unique index if not exists categories_default_slug
  on public.categories (slug) where household_id is null;

-- ---------------------------------------------------------------------
-- Money tables. All share: household_id, owner_id, visibility.
-- owner_id defaults to the caller, so the app never sends it.
-- ---------------------------------------------------------------------
create table if not exists public.expenses (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households (id) on delete cascade,
  owner_id uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  category_id uuid not null references public.categories (id) on delete restrict,
  amount_minor bigint not null check (amount_minor > 0),
  entry_date date not null default current_date,
  note text,
  visibility public.row_visibility not null default 'private',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.income (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households (id) on delete cascade,
  owner_id uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  category_id uuid not null references public.categories (id) on delete restrict,
  amount_minor bigint not null check (amount_minor > 0),
  entry_date date not null default current_date,
  note text,
  visibility public.row_visibility not null default 'private',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- category_id null = an overall budget (Budget.categoryId in the engine).
create table if not exists public.budgets (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households (id) on delete cascade,
  owner_id uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  category_id uuid references public.categories (id) on delete cascade,
  amount_minor bigint not null check (amount_minor > 0),
  period public.period_type not null default 'monthly',
  visibility public.row_visibility not null default 'private',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.to_pay_items (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households (id) on delete cascade,
  owner_id uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  name text not null check (length(trim(name)) > 0),
  amount_minor bigint not null check (amount_minor > 0),
  due_date date not null,
  paid_at timestamptz,
  visibility public.row_visibility not null default 'private',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.goals (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households (id) on delete cascade,
  owner_id uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  name text not null check (length(trim(name)) > 0),
  target_minor bigint not null check (target_minor > 0),
  visibility public.row_visibility not null default 'private',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- A withdrawal is a negative amount (GoalContribution in the engine).
create table if not exists public.goal_contributions (
  id uuid primary key default gen_random_uuid(),
  goal_id uuid not null references public.goals (id) on delete cascade,
  user_id uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  amount_minor bigint not null check (amount_minor <> 0),
  contributed_on date not null default current_date,
  created_at timestamptz not null default now()
);

-- Export history (Phase 8). scope 'mine' or 'ours' matches the engine Scope.
create table if not exists public.reports (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households (id) on delete cascade,
  owner_id uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  scope text not null check (scope in ('mine', 'ours')),
  format text not null check (format in ('pdf', 'csv')),
  range_start date not null,
  range_end date not null check (range_end >= range_start),
  file_path text,
  created_at timestamptz not null default now()
);

-- Budget alerts already fired, so each fires once per user, period and
-- level (BudgetEvent.dedupeKey in lib/core/engine/alerts.dart).
create table if not exists public.budget_alerts (
  dedupe_key text primary key,
  user_id uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  period public.period_type not null,
  period_start date not null,
  level public.alert_level not null,
  pct_bps integer not null,
  fired_at timestamptz not null default now()
);

-- ---------------------------------------------------------------------
-- Indexes
-- ---------------------------------------------------------------------
create index if not exists expenses_household_date on public.expenses (household_id, entry_date desc);
create index if not exists expenses_owner on public.expenses (owner_id);
create index if not exists income_household_date on public.income (household_id, entry_date desc);
create index if not exists income_owner on public.income (owner_id);
create index if not exists budgets_household on public.budgets (household_id);
create index if not exists to_pay_household_due on public.to_pay_items (household_id, due_date);
create index if not exists goals_household on public.goals (household_id);
create index if not exists goal_contributions_goal on public.goal_contributions (goal_id);
create index if not exists categories_household on public.categories (household_id);
create index if not exists reports_household on public.reports (household_id);

-- ---------------------------------------------------------------------
-- Triggers
-- ---------------------------------------------------------------------

-- Keep updated_at current.
create or replace function public.touch_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

-- RLS cannot compare old and new values, so this stops an update from
-- moving a row to another owner or household.
create or replace function public.protect_ownership()
returns trigger language plpgsql as $$
begin
  if new.owner_id is distinct from old.owner_id
     or new.household_id is distinct from old.household_id then
    raise exception 'owner_id and household_id cannot be changed';
  end if;
  return new;
end;
$$;

do $$
declare t text;
begin
  foreach t in array array['expenses', 'income', 'budgets', 'to_pay_items', 'goals'] loop
    execute format('drop trigger if exists %I_touch on public.%I', t, t);
    execute format(
      'create trigger %I_touch before update on public.%I
       for each row execute function public.touch_updated_at()', t, t);
    execute format('drop trigger if exists %I_protect on public.%I', t, t);
    execute format(
      'create trigger %I_protect before update on public.%I
       for each row execute function public.protect_ownership()', t, t);
  end loop;
end $$;

drop trigger if exists profiles_touch on public.profiles;
create trigger profiles_touch before update on public.profiles
  for each row execute function public.touch_updated_at();

-- Create a profile the moment someone signs up.
create or replace function public.handle_new_user()
returns trigger
language plpgsql security definer set search_path = public
as $$
begin
  insert into public.profiles (id, email, display_name)
  values (
    new.id,
    new.email,
    coalesce(new.raw_user_meta_data ->> 'display_name', '')
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Accounts that signed up before this migration get a profile too.
insert into public.profiles (id, email, display_name)
select u.id, u.email, coalesce(u.raw_user_meta_data ->> 'display_name', '')
from auth.users u
on conflict (id) do nothing;

-- ---------------------------------------------------------------------
-- Household RPCs (Phase 5). Called from the app with supabase.rpc(...).
-- ---------------------------------------------------------------------

-- 8 characters without look-alikes (no 0/O, 1/I/L).
create or replace function public.new_invite_code()
returns text language plpgsql volatile as $$
declare
  alphabet constant text := 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
  code text;
begin
  loop
    code := '';
    for i in 1..8 loop
      code := code || substr(alphabet, 1 + floor(random() * length(alphabet))::int, 1);
    end loop;
    exit when not exists (select 1 from public.households where invite_code = code);
  end loop;
  return code;
end;
$$;

create or replace function public.create_household(household_name text default 'Our Household')
returns public.households
language plpgsql security definer set search_path = public
as $$
declare h public.households;
begin
  if auth.uid() is null then
    raise exception 'not signed in';
  end if;
  if exists (select 1 from public.household_members where user_id = auth.uid()) then
    raise exception 'already in a household';
  end if;
  insert into public.households (name, invite_code, created_by)
  values (coalesce(nullif(trim(household_name), ''), 'Our Household'),
          public.new_invite_code(), auth.uid())
  returning * into h;
  insert into public.household_members (household_id, user_id, role)
  values (h.id, auth.uid(), 'owner');
  return h;
end;
$$;

create or replace function public.join_household(code text)
returns public.households
language plpgsql security definer set search_path = public
as $$
declare h public.households;
begin
  if auth.uid() is null then
    raise exception 'not signed in';
  end if;
  if exists (select 1 from public.household_members where user_id = auth.uid()) then
    raise exception 'already in a household';
  end if;
  select * into h from public.households
  where invite_code = upper(trim(code));
  if h.id is null then
    raise exception 'invalid invite code';
  end if;
  insert into public.household_members (household_id, user_id, role)
  values (h.id, auth.uid(), 'member');
  return h;
end;
$$;

-- Owners can issue a new code, which invalidates the old one.
create or replace function public.regenerate_invite_code()
returns text
language plpgsql security definer set search_path = public
as $$
declare
  hid uuid;
  code text;
begin
  select household_id into hid from public.household_members
  where user_id = auth.uid() and role = 'owner';
  if hid is null then
    raise exception 'only the household owner can do this';
  end if;
  code := public.new_invite_code();
  update public.households set invite_code = code where id = hid;
  return code;
end;
$$;

revoke execute on function public.new_invite_code() from public, anon, authenticated;
revoke execute on function public.create_household(text) from public, anon;
revoke execute on function public.join_household(text) from public, anon;
revoke execute on function public.regenerate_invite_code() from public, anon;
grant execute on function public.create_household(text) to authenticated;
grant execute on function public.join_household(text) to authenticated;
grant execute on function public.regenerate_invite_code() to authenticated;

-- ---------------------------------------------------------------------
-- Row Level Security
-- ---------------------------------------------------------------------
alter table public.profiles enable row level security;
alter table public.households enable row level security;
alter table public.household_members enable row level security;
alter table public.categories enable row level security;
alter table public.expenses enable row level security;
alter table public.income enable row level security;
alter table public.budgets enable row level security;
alter table public.to_pay_items enable row level security;
alter table public.goals enable row level security;
alter table public.goal_contributions enable row level security;
alter table public.reports enable row level security;
alter table public.budget_alerts enable row level security;

-- Profiles: read yourself and your household members; edit only yourself.
drop policy if exists profiles_select on public.profiles;
create policy profiles_select on public.profiles for select to authenticated
  using (
    id = auth.uid()
    or exists (
      select 1 from public.household_members m
      where m.user_id = profiles.id
        and m.household_id = public.my_household_id()
    )
  );
drop policy if exists profiles_update on public.profiles;
create policy profiles_update on public.profiles for update to authenticated
  using (id = auth.uid()) with check (id = auth.uid());

-- Households: members read. Creation and joining go through the RPCs.
drop policy if exists households_select on public.households;
create policy households_select on public.households for select to authenticated
  using (public.is_household_member(id));
drop policy if exists households_update on public.households;
create policy households_update on public.households for update to authenticated
  using (public.is_household_member(id)) with check (public.is_household_member(id));

-- Members: read your household's members; leave by deleting your own row.
drop policy if exists members_select on public.household_members;
create policy members_select on public.household_members for select to authenticated
  using (public.is_household_member(household_id));
drop policy if exists members_leave on public.household_members;
create policy members_leave on public.household_members for delete to authenticated
  using (user_id = auth.uid());

-- Categories: defaults for everyone; household categories shared by both.
drop policy if exists categories_select on public.categories;
create policy categories_select on public.categories for select to authenticated
  using (household_id is null or public.is_household_member(household_id));
drop policy if exists categories_write on public.categories;
create policy categories_write on public.categories for all to authenticated
  using (household_id is not null and public.is_household_member(household_id))
  with check (household_id is not null and public.is_household_member(household_id));

-- Expenses and income: anyone in scope reads; only the owner writes.
do $$
declare t text;
begin
  foreach t in array array['expenses', 'income'] loop
    execute format('drop policy if exists %I_select on public.%I', t, t);
    execute format(
      'create policy %I_select on public.%I for select to authenticated
       using (public.can_see_row(household_id, owner_id, visibility))', t, t);
    execute format('drop policy if exists %I_insert on public.%I', t, t);
    execute format(
      'create policy %I_insert on public.%I for insert to authenticated
       with check (owner_id = auth.uid() and public.is_household_member(household_id))', t, t);
    execute format('drop policy if exists %I_update on public.%I', t, t);
    execute format(
      'create policy %I_update on public.%I for update to authenticated
       using (owner_id = auth.uid())
       with check (owner_id = auth.uid() and public.is_household_member(household_id))', t, t);
    execute format('drop policy if exists %I_delete on public.%I', t, t);
    execute format(
      'create policy %I_delete on public.%I for delete to authenticated
       using (owner_id = auth.uid())', t, t);
  end loop;
end $$;

-- Budgets, bills and goals: shared rows are editable by both partners,
-- private rows only by their owner (roadmap Phase 5, point 5).
do $$
declare t text;
begin
  foreach t in array array['budgets', 'to_pay_items', 'goals'] loop
    execute format('drop policy if exists %I_select on public.%I', t, t);
    execute format(
      'create policy %I_select on public.%I for select to authenticated
       using (public.can_see_row(household_id, owner_id, visibility))', t, t);
    execute format('drop policy if exists %I_insert on public.%I', t, t);
    execute format(
      'create policy %I_insert on public.%I for insert to authenticated
       with check (owner_id = auth.uid() and public.is_household_member(household_id))', t, t);
    execute format('drop policy if exists %I_update on public.%I', t, t);
    execute format(
      'create policy %I_update on public.%I for update to authenticated
       using (public.can_see_row(household_id, owner_id, visibility))
       with check (public.can_see_row(household_id, owner_id, visibility))', t, t);
    execute format('drop policy if exists %I_delete on public.%I', t, t);
    execute format(
      'create policy %I_delete on public.%I for delete to authenticated
       using (public.can_see_row(household_id, owner_id, visibility))', t, t);
  end loop;
end $$;

-- Goal contributions follow the goal they belong to. You write your own.
drop policy if exists contributions_select on public.goal_contributions;
create policy contributions_select on public.goal_contributions for select to authenticated
  using (exists (
    select 1 from public.goals g
    where g.id = goal_id
      and public.can_see_row(g.household_id, g.owner_id, g.visibility)
  ));
drop policy if exists contributions_insert on public.goal_contributions;
create policy contributions_insert on public.goal_contributions for insert to authenticated
  with check (
    user_id = auth.uid()
    and exists (
      select 1 from public.goals g
      where g.id = goal_id
        and public.can_see_row(g.household_id, g.owner_id, g.visibility)
    )
  );
drop policy if exists contributions_delete on public.goal_contributions;
create policy contributions_delete on public.goal_contributions for delete to authenticated
  using (user_id = auth.uid());

-- Reports and alerts are personal.
drop policy if exists reports_own on public.reports;
create policy reports_own on public.reports for all to authenticated
  using (owner_id = auth.uid())
  with check (owner_id = auth.uid() and public.is_household_member(household_id));

drop policy if exists alerts_own on public.budget_alerts;
create policy alerts_own on public.budget_alerts for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

-- ---------------------------------------------------------------------
-- Default categories: the seven in lib/features/transactions/domain/
-- seed_categories.dart (expense), plus starter income categories.
-- ---------------------------------------------------------------------
insert into public.categories (slug, kind, name, sort_order) values
  ('food',          'expense', 'Food & Dining',     0),
  ('bills',         'expense', 'Bills & Utilities', 1),
  ('transport',     'expense', 'Transportation',    2),
  ('education',     'expense', 'Education',         3),
  ('leisure',       'expense', 'Leisure',           4),
  ('shopping',      'expense', 'Shopping',          5),
  ('health',        'expense', 'Health',            6),
  -- TODO(design): confirm the income categories.
  ('salary',        'income',  'Salary',            0),
  ('allowance',     'income',  'Allowance',         1),
  ('other_income',  'income',  'Other',             2)
on conflict (slug) where household_id is null do nothing;

-- ---------------------------------------------------------------------
-- Realtime: both partners' dashboards update live. Realtime applies the
-- same RLS, so private rows never reach the other phone.
-- ---------------------------------------------------------------------
do $$
declare t text;
begin
  foreach t in array array[
    'expenses', 'income', 'budgets', 'to_pay_items', 'goals',
    'goal_contributions', 'household_members', 'categories'
  ] loop
    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = t
    ) then
      execute format('alter publication supabase_realtime add table public.%I', t);
    end if;
  end loop;
end $$;

-- ---------------------------------------------------------------------
-- Storage: avatars. Each user writes only to a folder named by their id,
-- e.g. avatars/<uid>/avatar.png. Mascot art ships inside the app bundle.
-- ---------------------------------------------------------------------
insert into storage.buckets (id, name, public)
values ('avatars', 'avatars', false)
on conflict (id) do nothing;

drop policy if exists avatars_read on storage.objects;
create policy avatars_read on storage.objects for select to authenticated
  using (bucket_id = 'avatars');

drop policy if exists avatars_write on storage.objects;
create policy avatars_write on storage.objects for insert to authenticated
  with check (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text);

drop policy if exists avatars_update on storage.objects;
create policy avatars_update on storage.objects for update to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text);

drop policy if exists avatars_delete on storage.objects;
create policy avatars_delete on storage.objects for delete to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text);
