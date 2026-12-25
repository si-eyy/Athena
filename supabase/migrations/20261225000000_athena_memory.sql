-- =====================================================================
-- Athena BT: Athena's own database
--
--   athena_chats     one row per conversation, for the history page
--   athena_messages  the questions and answers in it
--   athena_memories  short facts about you or your partner, which she uses
--                    in her answers
--
-- Everything here is personal: each user reads and changes only their own
-- rows. A partner in the same household sees none of it.
--
-- Run once in the SQL editor after 20261211000000_profile_pictures.sql.
-- Safe to run again.
-- =====================================================================

create table if not exists public.athena_chats (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  title text not null default '' check (length(title) <= 120),
  created_at timestamptz not null default now(),
  -- When its newest message was written.
  updated_at timestamptz not null default now()
);

create table if not exists public.athena_messages (
  id uuid primary key default gen_random_uuid(),
  chat_id uuid not null references public.athena_chats (id) on delete cascade,
  user_id uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  from_athena boolean not null,
  body text not null check (length(body) between 1 and 8000),
  -- The user's rating of an answer: helpful, not helpful, or not rated.
  feedback boolean,
  created_at timestamptz not null default now()
);

create table if not exists public.athena_memories (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  -- Who the fact is about. Written by the user either way.
  about text not null check (about in ('me', 'partner')),
  body text not null check (length(body) between 1 and 300),
  created_at timestamptz not null default now()
);

create index if not exists athena_chats_recent on public.athena_chats (user_id, updated_at desc);
create index if not exists athena_messages_chat on public.athena_messages (chat_id, created_at);
create index if not exists athena_messages_user on public.athena_messages (user_id);
create index if not exists athena_memories_user on public.athena_memories (user_id, created_at);

-- A new message moves its chat to the top of the history.
create or replace function public.touch_athena_chat()
returns trigger language plpgsql set search_path = public as $$
begin
  update public.athena_chats
  set updated_at = greatest(updated_at, new.created_at)
  where id = new.chat_id;
  return new;
end;
$$;

drop trigger if exists athena_messages_touch on public.athena_messages;
create trigger athena_messages_touch after insert on public.athena_messages
  for each row execute function public.touch_athena_chat();

-- ---------------------------------------------------------------------
-- Row Level Security: your own rows only.
-- ---------------------------------------------------------------------
alter table public.athena_chats enable row level security;
alter table public.athena_messages enable row level security;
alter table public.athena_memories enable row level security;

drop policy if exists athena_chats_own on public.athena_chats;
create policy athena_chats_own on public.athena_chats for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

-- A message also has to belong to one of your own chats.
drop policy if exists athena_messages_own on public.athena_messages;
create policy athena_messages_own on public.athena_messages for all to authenticated
  using (user_id = auth.uid())
  with check (
    user_id = auth.uid()
    and exists (
      select 1 from public.athena_chats c
      where c.id = chat_id and c.user_id = auth.uid()
    )
  );

drop policy if exists athena_memories_own on public.athena_memories;
create policy athena_memories_own on public.athena_memories for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

-- Signed-in users only (their rows still go through the rules above).
revoke all on public.athena_chats, public.athena_messages, public.athena_memories
  from anon;
grant select, insert, update, delete
  on public.athena_chats, public.athena_messages, public.athena_memories
  to authenticated;
