-- =====================================================================
-- Athena BT: household join and leave (Roadmap Phase 5)
--
-- Every money row needs a household, so the app gives each user a solo
-- household as soon as they finish onboarding. This migration lets a solo
-- user join their partner WITH their data:
--
--   join_household(code)
--     * the household already has 2 people -> 'household is full'
--     * caller has no household            -> joins
--     * caller is alone in their household -> their rows move to the
--                                             partner's household and the
--                                             empty one is deleted
--     * caller already has a partner       -> 'already in a household'
--
--   leave_household()
--     removes the caller; if the owner leaves, the longest-standing member
--     becomes owner (so someone can still issue invite codes). The
--     household and its rows are never deleted here.
--
-- Run once in the SQL editor after 20261204000000_initial_schema.sql.
-- Safe to run again.
-- =====================================================================

-- Rows may change household only inside these security-definer functions
-- (which run as the table owner). API users ("authenticated", "anon")
-- still cannot move or re-own a row.
create or replace function public.protect_ownership()
returns trigger language plpgsql as $$
begin
  if current_user in ('authenticated', 'anon')
     and (new.owner_id is distinct from old.owner_id
          or new.household_id is distinct from old.household_id) then
    raise exception 'owner_id and household_id cannot be changed';
  end if;
  return new;
end;
$$;

create or replace function public.join_household(code text)
returns public.households
language plpgsql security definer set search_path = public
as $$
declare
  h public.households;
  old_hid uuid;
  others integer;
begin
  if auth.uid() is null then
    raise exception 'not signed in';
  end if;

  select * into h from public.households
  where invite_code = upper(trim(code))
  for update;  -- two people joining at once cannot both get the last seat
  if h.id is null then
    raise exception 'invalid invite code';
  end if;

  select household_id into old_hid from public.household_members
  where user_id = auth.uid();

  if old_hid = h.id then
    return h;  -- already a member: nothing to do
  end if;

  -- A household is two partners at most.
  if (select count(*) from public.household_members
      where household_id = h.id) >= 2 then
    raise exception 'household is full';
  end if;

  if old_hid is not null then
    select count(*) into others from public.household_members
    where household_id = old_hid and user_id <> auth.uid();
    if others > 0 then
      raise exception 'already in a household';
    end if;

    -- Solo household: bring everything along, then remove it.
    update public.expenses     set household_id = h.id where household_id = old_hid;
    update public.income       set household_id = h.id where household_id = old_hid;
    update public.budgets      set household_id = h.id where household_id = old_hid;
    update public.to_pay_items set household_id = h.id where household_id = old_hid;
    update public.goals        set household_id = h.id where household_id = old_hid;
    update public.reports      set household_id = h.id where household_id = old_hid;
    update public.categories   set household_id = h.id where household_id = old_hid;
    delete from public.household_members where household_id = old_hid;
    delete from public.households where id = old_hid;
  end if;

  insert into public.household_members (household_id, user_id, role)
  values (h.id, auth.uid(), 'member');
  return h;
end;
$$;

create or replace function public.leave_household()
returns void
language plpgsql security definer set search_path = public
as $$
declare
  hid uuid;
begin
  if auth.uid() is null then
    raise exception 'not signed in';
  end if;

  delete from public.household_members
  where user_id = auth.uid()
  returning household_id into hid;

  if hid is not null and not exists (
    select 1 from public.household_members
    where household_id = hid and role = 'owner'
  ) then
    update public.household_members set role = 'owner'
    where (household_id, user_id) = (
      select household_id, user_id from public.household_members
      where household_id = hid
      order by joined_at
      limit 1
    );
  end if;
end;
$$;

revoke execute on function public.join_household(text) from public, anon;
grant execute on function public.join_household(text) to authenticated;
revoke execute on function public.leave_household() from public, anon;
grant execute on function public.leave_household() to authenticated;
