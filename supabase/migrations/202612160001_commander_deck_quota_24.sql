-- Run once in the Supabase SQL Editor after the existing Commander migrations.
-- Keeps the separate per-account counter for each format; preserves decks and counts.
begin;

alter table public.grand_commander_deck_quota
  drop constraint if exists grand_commander_deck_quota_deck_count_check,
  add constraint grand_commander_deck_quota_deck_count_check check (deck_count between 0 and 24);

alter table public.small_grand_commander_deck_quota
  drop constraint if exists small_grand_commander_deck_quota_deck_count_check,
  add constraint small_grand_commander_deck_quota_deck_count_check check (deck_count between 0 and 24);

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
      where q.deck_count < 24;
    if not found then
      raise exception 'deck_limit_reached: at most 24 Commander decks per account'
        using errcode = 'check_violation';
    end if;
  end if;
  return null;
end;
$$;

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
      where q.deck_count < 24;
    if not found then
      raise exception 'deck_limit_reached: at most 24 Grand Commander decks per account'
        using errcode = 'check_violation';
    end if;
  end if;
  return null;
end;
$$;

create or replace function public.track_small_grand_commander_deck_quota()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if tg_op = 'TRUNCATE' then
    delete from public.small_grand_commander_deck_quota;
    return null;
  end if;

  if tg_op = 'UPDATE' and new.user_id is not distinct from old.user_id then
    return null;
  end if;

  if tg_op in ('UPDATE', 'DELETE') then
    update public.small_grand_commander_deck_quota
      set deck_count = deck_count - 1
      where user_id = old.user_id;
  end if;

  if tg_op in ('INSERT', 'UPDATE') then
    insert into public.small_grand_commander_deck_quota as q (user_id, deck_count)
      values (new.user_id, 1)
      on conflict (user_id) do update set deck_count = q.deck_count + 1
      where q.deck_count < 24;
    if not found then
      raise exception 'deck_limit_reached: at most 24 Compact Grand Commander decks per account'
        using errcode = 'check_violation';
    end if;
  end if;
  return null;
end;
$$;

commit;
