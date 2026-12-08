-- Apply after 202612080001_commander_decks.sql.
-- Standard stays at 24. Each Commander variant has its own 18-deck cap.
begin;

-- Keep the existing counter range (0..24) so legacy accounts above 18 can
-- still edit and delete their decks. Only new rows/transfers are capped at 18.
lock table public.commander_decks in access exclusive mode;

create or replace function public.track_commander_deck_quota()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if tg_op = 'TRUNCATE' then
    delete from public.commander_deck_quota;
    return null;
  end if;

  if tg_op = 'UPDATE' and new.user_id is not distinct from old.user_id then
    return null;
  end if;

  if tg_op in ('UPDATE', 'DELETE') then
    update public.commander_deck_quota
      set deck_count = deck_count - 1
      where user_id = old.user_id;
  end if;

  if tg_op in ('INSERT', 'UPDATE') then
    insert into public.commander_deck_quota as q (user_id, deck_count)
      values (new.user_id, 1)
      on conflict (user_id) do update set deck_count = q.deck_count + 1
      where q.deck_count < 18;
    if not found then
      raise exception 'deck_limit_reached: at most 18 Commander decks per account'
        using errcode = 'check_violation';
    end if;
  end if;
  return null;
end;
$$;

revoke all on function public.track_commander_deck_quota() from public, anon, authenticated;
-- Separate table keeps both old clients and the original Commander list working.
create table if not exists public.grand_commander_decks (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  name text not null check (char_length(btrim(name)) between 1 and 60),
  content jsonb not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint grand_commander_decks_content_format check (
    jsonb_typeof(content) = 'object'
    and coalesce(content -> 'format' = '"grand_commander"'::jsonb, false)
    and coalesce(jsonb_typeof(content -> 'commander') = 'string', false)
    and coalesce(length(btrim(content ->> 'commander')) > 0, false)
    and coalesce(jsonb_typeof(content -> 'cards') = 'object', false)
  )
);

create index if not exists grand_commander_decks_user_updated_idx
  on public.grand_commander_decks (user_id, updated_at desc);

drop trigger if exists grand_commander_decks_set_updated_at on public.grand_commander_decks;
create trigger grand_commander_decks_set_updated_at
before update on public.grand_commander_decks
for each row execute function public.set_updated_at();

alter table public.grand_commander_decks enable row level security;
drop policy if exists "Users can manage their own Grand Commander decks" on public.grand_commander_decks;
create policy "Users can manage their own Grand Commander decks"
  on public.grand_commander_decks for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

revoke all on public.grand_commander_decks from public, anon, authenticated;
grant select, insert, update, delete on public.grand_commander_decks to authenticated;

-- The counter row, not an MVCC count(*) snapshot, arbitrates parallel writes.
-- RLS and grants keep it out of the player-facing API.
create table if not exists public.grand_commander_deck_quota (
  user_id uuid primary key references auth.users (id) on delete cascade,
  deck_count integer not null check (deck_count between 0 and 18)
);
alter table public.grand_commander_deck_quota enable row level security;
revoke all on public.grand_commander_deck_quota from public, anon, authenticated;

-- Keep the seed and trigger installation atomic on repeat runs too.
lock table public.grand_commander_decks in access exclusive mode;
delete from public.grand_commander_deck_quota;
insert into public.grand_commander_deck_quota (user_id, deck_count)
select user_id, count(*)::integer from public.grand_commander_decks group by user_id;

create or replace function public.track_grand_commander_deck_quota()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if tg_op = 'TRUNCATE' then
    delete from public.grand_commander_deck_quota;
    return null;
  end if;

  if tg_op = 'UPDATE' and new.user_id is not distinct from old.user_id then
    return null;
  end if;

  if tg_op in ('UPDATE', 'DELETE') then
    update public.grand_commander_deck_quota
      set deck_count = deck_count - 1
      where user_id = old.user_id;
  end if;

  if tg_op in ('INSERT', 'UPDATE') then
    insert into public.grand_commander_deck_quota as q (user_id, deck_count)
      values (new.user_id, 1)
      on conflict (user_id) do update set deck_count = q.deck_count + 1
      where q.deck_count < 18;
    if not found then
      raise exception 'deck_limit_reached: at most 18 Grand Commander decks per account'
        using errcode = 'check_violation';
    end if;
  end if;
  return null;
end;
$$;

revoke all on function public.track_grand_commander_deck_quota() from public, anon, authenticated;
drop trigger if exists grand_commander_decks_track_quota on public.grand_commander_decks;
create trigger grand_commander_decks_track_quota
after insert or update of user_id or delete on public.grand_commander_decks
for each row execute function public.track_grand_commander_deck_quota();
drop trigger if exists grand_commander_decks_reset_quota on public.grand_commander_decks;
create trigger grand_commander_decks_reset_quota
after truncate on public.grand_commander_decks
for each statement execute function public.track_grand_commander_deck_quota();

commit;
