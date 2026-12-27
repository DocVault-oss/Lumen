-- Lumen · streaming sources + episodes. Run once in Supabase > SQL Editor. Safe to re-run.
-- If you already ran the old setup, this just adds the episodes column and re-creates the policies.

create table if not exists public.lumen_streams (
  request_id text primary key,
  provider text not null check (provider in ('drive','mega')),
  url text not null,
  status text not null default 'draft' check (status in ('draft','ready','broken')),
  notes text not null default '',
  episodes jsonb not null default '[]'::jsonb,
  updated_at timestamptz not null default now()
);

-- Existing installs: add the episodes column (safe to re-run).
alter table public.lumen_streams add column if not exists episodes jsonb not null default '[]'::jsonb;

alter table public.lumen_streams enable row level security;
revoke all on public.lumen_streams from anon;
grant select, insert, update, delete on public.lumen_streams to authenticated;

drop policy if exists "admins manage streams" on public.lumen_streams;
create policy "admins manage streams" on public.lumen_streams for all to authenticated
  using (exists (select 1 from public.admins a where a.user_id = auth.uid()))
  with check (exists (select 1 from public.admins a where a.user_id = auth.uid()));

-- Viewers: see which requests are ready; only signed-in users get the link. Notes stay private.
create or replace function public.lumen_ready_ids() returns setof text
language sql stable security definer set search_path = '' as
$$ select request_id from public.lumen_streams where status = 'ready' $$;
create or replace function public.lumen_watch(rid text) returns text
language sql stable security definer set search_path = '' as
$$ select url from public.lumen_streams where request_id = rid and status = 'ready' and auth.uid() is not null $$;
revoke all on function public.lumen_ready_ids() from public;
revoke all on function public.lumen_watch(text) from public, anon;
grant execute on function public.lumen_ready_ids() to anon, authenticated;
grant execute on function public.lumen_watch(text) to authenticated;