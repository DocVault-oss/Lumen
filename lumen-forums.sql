-- Lumen Community. Run in Supabase > SQL Editor. Safe to re-run. Needs the existing public.admins table.
-- Undo the broad access an earlier build gave forum mods.
do $$ declare t text; begin foreach t in array array['requests','comments','upvotes','lumen_streams'] loop
  if to_regclass('public.'||t) is not null then execute format('drop policy if exists "lumen mods" on public.%I', t); end if; end loop; end $$;

create table if not exists public.lumen_mods (email text primary key check (email = lower(email)));
create or replace function public.lumen_is_admin() returns boolean language sql stable security definer set search_path = public as $$ select exists (select 1 from admins where user_id = auth.uid()) $$;
create or replace function public.lumen_is_mod() returns boolean language sql stable security definer set search_path = public as $$ select exists (select 1 from lumen_mods where email = lower(auth.jwt()->>'email')) $$;
create or replace function public.lumen_staff() returns boolean language sql stable security definer set search_path = public as $$ select lumen_is_admin() or lumen_is_mod() $$;

create table if not exists public.lumen_forum_boards (slug text primary key check (slug ~ '^[a-z0-9-]{2,}$'), name text not null check (char_length(name) <= 30));
insert into public.lumen_forum_boards values ('general','General'),('announcements','Announcements'),('help','Help'),('bugs','Bug reports') on conflict do nothing;
create table if not exists public.lumen_forum_posts (
  id bigint generated always as identity primary key, board text not null references public.lumen_forum_boards,
  thread_id bigint references public.lumen_forum_posts on delete cascade, user_id uuid not null default auth.uid(),
  name text not null check (char_length(name) between 1 and 24), subject text not null default '' check (char_length(subject) <= 80),
  link text not null default '' check (char_length(link) <= 120), body text not null check (char_length(body) between 1 and 2000),
  pinned boolean not null default false, locked boolean not null default false, hidden boolean not null default false,
  deleted boolean not null default false, solved boolean not null default false, created_at timestamptz not null default now());
create or replace function public.lumen_open(t bigint) returns boolean language sql stable security definer set search_path = public as $$ select t is null or exists (select 1 from lumen_forum_posts where id = t and not locked and not hidden and not deleted) $$;
create table if not exists public.lumen_forum_reports (id bigint generated always as identity primary key, post_id bigint not null references public.lumen_forum_posts on delete cascade, reason text not null check (char_length(reason) <= 200), done boolean not null default false, created_at timestamptz not null default now());
create table if not exists public.lumen_forum_log (id bigint generated always as identity primary key, actor text default (auth.jwt()->>'email'), action text not null, target text not null, created_at timestamptz not null default now());
create table if not exists public.lumen_forum_chat (id bigint generated always as identity primary key, author text default (auth.jwt()->>'email'), body text not null check (char_length(body) between 1 and 500), created_at timestamptz not null default now());
create table if not exists public.lumen_config (key text primary key, value text not null default '');

do $$ declare t text; p record; begin
  foreach t in array array['lumen_mods','lumen_forum_boards','lumen_forum_posts','lumen_forum_reports','lumen_forum_log','lumen_forum_chat','lumen_config'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from anon, authenticated', t);
    for p in select policyname from pg_policies where schemaname='public' and tablename=t loop execute format('drop policy %I on public.%I', p.policyname, t); end loop;
  end loop; end $$;

grant select, insert, delete on public.lumen_mods to authenticated;
create policy admin_only on public.lumen_mods for all to authenticated using (lumen_is_admin()) with check (lumen_is_admin());
grant select on public.lumen_forum_boards, public.lumen_forum_posts, public.lumen_config to anon, authenticated;
grant insert on public.lumen_forum_boards to authenticated;
create policy r on public.lumen_forum_boards for select using (true);
create policy i on public.lumen_forum_boards for insert to authenticated with check (true);
-- column grants: members cannot set user_id or moderation flags
grant insert (board, thread_id, name, subject, link, body) on public.lumen_forum_posts to authenticated;
grant update (pinned, locked, hidden, deleted, solved) on public.lumen_forum_posts to authenticated;
create policy r on public.lumen_forum_posts for select using ((not hidden and not deleted) or lumen_staff());
create policy i on public.lumen_forum_posts for insert to authenticated with check (lumen_open(thread_id) and (board <> 'announcements' or lumen_staff()));
create policy u on public.lumen_forum_posts for update to authenticated using (lumen_staff()) with check (lumen_staff());
grant insert (post_id, reason) on public.lumen_forum_reports to authenticated;
grant select, update on public.lumen_forum_reports to authenticated;
create policy i on public.lumen_forum_reports for insert to authenticated with check (true);
create policy s on public.lumen_forum_reports for select to authenticated using (lumen_staff());
create policy u on public.lumen_forum_reports for update to authenticated using (lumen_staff());
grant select on public.lumen_forum_log, public.lumen_forum_chat to authenticated;
grant insert (action, target) on public.lumen_forum_log to authenticated;
grant insert (body) on public.lumen_forum_chat to authenticated;
create policy s on public.lumen_forum_log for all to authenticated using (lumen_staff()) with check (lumen_staff());
create policy s on public.lumen_forum_chat for all to authenticated using (lumen_staff()) with check (lumen_staff());
grant insert, update on public.lumen_config to authenticated;
create policy r on public.lumen_config for select using (true);
create policy w on public.lumen_config for all to authenticated using (lumen_is_admin()) with check (lumen_is_admin());
