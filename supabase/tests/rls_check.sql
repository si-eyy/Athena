-- =====================================================================
-- Row Level Security check (Roadmap Phase 10).
--
-- Paste into the Supabase SQL editor AFTER all the migrations and run.
-- It creates three throwaway users (Alex, Bea and an outsider, Cy), acts
-- as each one, and raises an error at the first leak. Everything is rolled
-- back at the end, so it leaves no data behind.
--
-- Success: the run finishes with "RLS check passed" in the notices.
-- =====================================================================
begin;

insert into auth.users (id, email, aud, role, raw_user_meta_data)
values
  ('00000000-0000-0000-0000-00000000000a', 'alex@rls.test', 'authenticated', 'authenticated', '{"display_name":"Alex"}'),
  ('00000000-0000-0000-0000-00000000000b', 'bea@rls.test',  'authenticated', 'authenticated', '{"display_name":"Bea"}'),
  ('00000000-0000-0000-0000-00000000000c', 'cy@rls.test',   'authenticated', 'authenticated', '{"display_name":"Cy"}'),
  ('00000000-0000-0000-0000-00000000000d', 'dee@rls.test',  'authenticated', 'authenticated', '{"display_name":"Dee"}');

create or replace function pg_temp.act_as(uid uuid) returns void language plpgsql as $$
begin
  perform set_config('role', 'postgres', true);
  perform set_config('request.jwt.claims',
    json_build_object('sub', uid, 'role', 'authenticated')::text, true);
  perform set_config('role', 'authenticated', true);
end $$;

create or replace function pg_temp.check(ok boolean, what text) returns void language plpgsql as $$
begin
  if not coalesce(ok, false) then
    raise exception 'RLS CHECK FAILED: %', what;
  end if;
  raise notice 'ok: %', what;
end $$;

do $$
declare
  alex constant uuid := '00000000-0000-0000-0000-00000000000a';
  bea  constant uuid := '00000000-0000-0000-0000-00000000000b';
  cy   constant uuid := '00000000-0000-0000-0000-00000000000c';
  dee  constant uuid := '00000000-0000-0000-0000-00000000000d';
  solo uuid;
  dee_solo uuid;
  hid uuid;
  code text;
  food uuid;
  shared_exp uuid;
  shared_budget uuid;
  chat uuid;
  n bigint;
  failed boolean;
begin
  select id into food from public.categories where slug = 'food' and household_id is null;
  perform pg_temp.check(food is not null, 'default categories are seeded');
  perform pg_temp.check(
    (select count(*) from public.profiles where id in (alex, bea, cy)) = 3,
    'signup trigger creates profiles');

  -- Alex creates the household and adds a private and a shared expense.
  perform pg_temp.act_as(alex);
  select h.id, h.invite_code into hid, code from public.create_household('Alex & Bea') h;
  perform pg_temp.check(length(code) = 8, 'create_household returns an invite code');

  insert into public.expenses (household_id, category_id, amount_minor, visibility)
  values (hid, food, 10000, 'private');
  insert into public.expenses (household_id, category_id, amount_minor, visibility)
  values (hid, food, 20000, 'shared') returning id into shared_exp;
  insert into public.budgets (household_id, amount_minor, period, visibility)
  values (hid, 500000, 'monthly', 'private');
  insert into public.budgets (household_id, amount_minor, period, visibility)
  values (hid, 900000, 'monthly', 'shared') returning id into shared_budget;
  perform pg_temp.check((select count(*) from public.expenses) = 2, 'Alex sees both own expenses');

  -- Bea joins with the code.
  perform pg_temp.act_as(bea);
  perform public.join_household(lower(code));  -- codes are case-insensitive
  perform pg_temp.check(public.my_household_id() = hid, 'Bea joined the household');

  select count(*) into n from public.expenses;
  perform pg_temp.check(n = 1, 'Bea sees only the shared expense, never Alex''s private one');
  perform pg_temp.check(
    (select sum(amount_minor) from public.expenses) = 20000, 'the visible expense is the shared one');
  perform pg_temp.check((select count(*) from public.budgets) = 1, 'Bea sees only the shared budget');
  perform pg_temp.check(
    (select count(*) from public.profiles) = 2, 'Bea sees her own and Alex''s profile');

  -- Bea cannot edit or delete Alex's expense, even the shared one.
  update public.expenses set amount_minor = 1 where id = shared_exp;
  get diagnostics n = row_count;
  perform pg_temp.check(n = 0, 'Bea cannot edit Alex''s shared expense');
  delete from public.expenses where id = shared_exp;
  get diagnostics n = row_count;
  perform pg_temp.check(n = 0, 'Bea cannot delete Alex''s shared expense');

  -- Bea cannot write a row as Alex.
  failed := false;
  begin
    insert into public.expenses (household_id, owner_id, category_id, amount_minor)
    values (hid, alex, food, 500);
  exception when insufficient_privilege or check_violation then failed := true;
  end;
  perform pg_temp.check(failed, 'Bea cannot insert an expense owned by Alex');

  -- Shared budgets are editable by both partners.
  update public.budgets set amount_minor = 800000 where id = shared_budget;
  get diagnostics n = row_count;
  perform pg_temp.check(n = 1, 'Bea can edit the shared budget');

  -- ...but nobody can take ownership of a row.
  failed := false;
  begin
    update public.budgets set owner_id = bea where id = shared_budget;
  exception when raise_exception then failed := true;
  end;
  perform pg_temp.check(failed, 'owner_id cannot be changed');

  -- Bea's private expense stays hidden from Alex.
  insert into public.expenses (household_id, category_id, amount_minor, visibility)
  values (hid, food, 777, 'private');
  perform pg_temp.act_as(alex);
  perform pg_temp.check(
    not exists (select 1 from public.expenses where amount_minor = 777),
    'Alex cannot see Bea''s private expense');

  -- What Alex tells Athena is his alone: chats, messages and memories.
  insert into public.athena_chats (title) values ('Can I buy shoes?')
  returning id into chat;
  insert into public.athena_messages (chat_id, from_athena, body, created_at)
  values (chat, false, 'Can I buy shoes?', now() + interval '1 hour');
  insert into public.athena_memories (about, body)
  values ('partner', 'Bea''s birthday is in May');
  perform pg_temp.check(
    (select updated_at > now() from public.athena_chats where id = chat),
    'a new message moves its chat up');
  -- The app saves with upserts, so saving the same row again must work.
  insert into public.athena_chats (id, title) values (chat, 'Shoes')
  on conflict (id) do update set title = excluded.title;
  perform pg_temp.check(
    (select title from public.athena_chats where id = chat) = 'Shoes',
    'Alex can save his chat again');

  perform pg_temp.act_as(bea);
  perform pg_temp.check((select count(*) from public.athena_chats) = 0, 'Bea sees none of Alex''s chats');
  perform pg_temp.check((select count(*) from public.athena_messages) = 0, 'Bea sees none of Alex''s messages');
  perform pg_temp.check((select count(*) from public.athena_memories) = 0, 'Bea sees nothing Alex told Athena');
  delete from public.athena_chats where id = chat;
  get diagnostics n = row_count;
  perform pg_temp.check(n = 0, 'Bea cannot delete Alex''s chat');
  failed := false;
  begin
    insert into public.athena_messages (chat_id, from_athena, body)
    values (chat, true, 'not yours');
  exception when insufficient_privilege or check_violation then failed := true;
  end;
  perform pg_temp.check(failed, 'Bea cannot write into Alex''s chat');

  perform pg_temp.act_as(alex);
  delete from public.athena_chats where id = chat;
  perform pg_temp.check(
    (select count(*) from public.athena_messages) = 0,
    'deleting a chat deletes its messages');

  -- The outsider sees nothing and cannot guess a code.
  perform pg_temp.act_as(cy);
  perform pg_temp.check((select count(*) from public.expenses) = 0, 'outsider sees no expenses');
  perform pg_temp.check((select count(*) from public.budgets) = 0, 'outsider sees no budgets');
  perform pg_temp.check((select count(*) from public.households) = 0, 'outsider sees no households');
  perform pg_temp.check((select count(*) from public.profiles) = 1, 'outsider sees only their own profile');
  failed := false;
  begin
    perform public.join_household('WRONGCDE');
  exception when raise_exception then failed := true;
  end;
  perform pg_temp.check(failed, 'a wrong invite code is rejected');

  failed := false;
  begin
    insert into public.expenses (household_id, category_id, amount_minor)
    values (hid, food, 100);
  exception when insufficient_privilege or check_violation then failed := true;
  end;
  perform pg_temp.check(failed, 'outsider cannot write into the household');

  -- Alex and Bea are two: nobody else may join them.
  perform pg_temp.act_as(cy);
  failed := false;
  begin
    perform public.join_household(code);
  exception when raise_exception then failed := sqlerrm = 'household is full';
  end;
  perform pg_temp.check(failed, 'a household of two is full');

  -- Cy starts a household. Bea already has a partner, so she cannot join it.
  select h.id, h.invite_code into solo, code from public.create_household('Cy home') h;
  perform pg_temp.act_as(bea);
  failed := false;
  begin
    perform public.join_household(code);
  exception when raise_exception then failed := sqlerrm = 'already in a household';
  end;
  perform pg_temp.check(failed, 'a paired member cannot join another household');

  -- Dee used the app alone first, then joins Cy: her rows come along.
  perform pg_temp.act_as(dee);
  select h.id into dee_solo from public.create_household('Dee solo') h;
  insert into public.expenses (household_id, category_id, amount_minor, visibility)
  values (dee_solo, food, 4242, 'private');
  insert into public.expenses (household_id, category_id, amount_minor, visibility)
  values (dee_solo, food, 4343, 'shared');
  perform public.join_household(code);
  perform pg_temp.check(public.my_household_id() = solo, 'solo Dee joined Cy''s household');
  perform pg_temp.check(
    (select count(*) from public.expenses where owner_id = dee and household_id = solo) = 2,
    'Dee''s solo rows moved with her');
  perform pg_temp.check(
    not exists (select 1 from public.households where id = dee_solo),
    'Dee''s empty solo household is gone');

  perform pg_temp.act_as(cy);
  perform pg_temp.check(
    exists (select 1 from public.expenses where amount_minor = 4343),
    'Cy sees Dee''s moved shared expense');
  perform pg_temp.check(
    not exists (select 1 from public.expenses where amount_minor = 4242),
    'Cy still cannot see Dee''s moved private expense');
  perform pg_temp.check(
    not exists (select 1 from public.expenses where household_id = hid),
    'Cy still sees nothing of Alex and Bea''s household');

  -- The owner leaves: the next member takes over.
  perform pg_temp.act_as(alex);
  perform public.leave_household();
  perform pg_temp.check(public.my_household_id() is null, 'Alex left');
  perform pg_temp.act_as(bea);
  perform pg_temp.check(
    (select role from public.household_members where user_id = bea) = 'owner',
    'Bea became owner when Alex left');

  perform set_config('role', 'postgres', true);
  raise notice 'RLS check passed';
end $$;

rollback;
