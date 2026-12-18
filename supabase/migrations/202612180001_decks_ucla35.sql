-- Run once in the Supabase SQL Editor for the existing project. Safe to re-run.
-- Uses existing Google users without reading or altering UCLA 1 deck tables.
begin;

create or replace function public.ucla35_valid_deck_content(deck jsonb)
returns boolean
language plpgsql immutable strict
set search_path = ''
as $$
declare
  cards jsonb;
  domains jsonb;
begin
  if jsonb_typeof(deck) <> 'object' then return false; end if;
  if exists (select 1 from jsonb_object_keys(deck) as k(key)
             where k.key not in ('cards','domains','description','featured')) then return false; end if;
  cards := deck -> 'cards';
  domains := deck -> 'domains';
  if jsonb_typeof(cards) is distinct from 'array'
     or jsonb_typeof(domains) is distinct from 'array' then return false; end if;
  -- Drafts may be incomplete. Match play still requires 15 legal, distinct cards and 1–2 domains.
  return jsonb_array_length(cards) <= 15
    and jsonb_array_length(domains) <= 2
    and not exists (
      select 1 from jsonb_array_elements(cards) as c(card)
      where jsonb_typeof(c.card) <> 'string' or (c.card #>> '{}') !~ '^[a-z0-9_]{1,90}$'
    )
    and (select count(distinct c.card) from jsonb_array_elements(cards) as c(card)) = jsonb_array_length(cards)
    and not exists (
      select 1 from jsonb_array_elements(domains) as d(domain)
      where jsonb_typeof(d.domain) <> 'string'
        or (d.domain #>> '{}') not in ('furia','fluxo','tormenta','devocao','natureza','montanha','trevas')
    )
    and (select count(distinct d.domain) from jsonb_array_elements(domains) as d(domain)) = jsonb_array_length(domains)
    and (not (deck ? 'description') or (jsonb_typeof(deck -> 'description') = 'string' and char_length(deck ->> 'description') <= 2000))
    and (not (deck ? 'featured') or (jsonb_typeof(deck -> 'featured') = 'string' and cards ? (deck ->> 'featured')));
end;
$$;

create table if not exists public.decks_ucla35 (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  slot smallint not null check (slot between 1 and 24),
  name text not null check (char_length(btrim(name)) between 1 and 60),
  content jsonb not null check (public.ucla35_valid_deck_content(content)),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint decks_ucla35_owner_slot unique (user_id, slot)
);

-- Same owner's inserts serialize; the unique slot constraint remains a hard backstop.
-- This function is invoker-security and cannot read another owner's rows through RLS.
create or replace function public.ucla35_deck_write()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if tg_op = 'INSERT' then
    perform pg_advisory_xact_lock(hashtextextended('ucla35:' || new.user_id::text, 0));
    select i into new.slot from generate_series(1,24) as slots(i)
      where not exists (select 1 from public.decks_ucla35 d where d.user_id = new.user_id and d.slot = slots.i)
      order by i limit 1;
    if new.slot is null then
      raise exception 'deck_limit_reached: at most 24 UCLA 3.5 decks per account' using errcode = 'check_violation';
    end if;
  end if;
  new.updated_at := clock_timestamp();
  return new;
end;
$$;

drop trigger if exists decks_ucla35_write on public.decks_ucla35;
create trigger decks_ucla35_write before insert or update on public.decks_ucla35
for each row execute function public.ucla35_deck_write();

create index if not exists decks_ucla35_owner_created_idx on public.decks_ucla35 (user_id,created_at desc);

alter table public.decks_ucla35 enable row level security;
drop policy if exists decks_ucla35_owner on public.decks_ucla35;
create policy decks_ucla35_owner on public.decks_ucla35 for all to authenticated
  using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);

revoke all on public.decks_ucla35 from public, anon, authenticated;
grant select, delete on public.decks_ucla35 to authenticated;
grant insert (name,content), update (name,content) on public.decks_ucla35 to authenticated;
revoke all on function public.ucla35_valid_deck_content(jsonb) from public, anon, authenticated;
grant execute on function public.ucla35_valid_deck_content(jsonb) to authenticated;
revoke all on function public.ucla35_deck_write() from public, anon, authenticated;
grant execute on function public.ucla35_deck_write() to authenticated;
notify pgrst, 'reload schema';

commit;
