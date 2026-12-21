-- Run this once in Supabase: SQL Editor -> New query -> paste -> Run
create table if not exists admins (email text primary key);
create table if not exists docs (
  col text not null, id text not null, data jsonb not null default '{}',
  primary key (col, id)
);
alter table docs enable row level security;

create or replace function is_admin() returns boolean
language sql security definer as $$
  select exists (select 1 from admins where email = auth.jwt() ->> 'email')
$$;

create policy "anyone can read" on docs for select using (true);
create policy "signed-in users add requests and comments" on docs for insert to authenticated
  with check (col in ('requests','comments') and data ->> 'uid' = auth.uid()::text);
create policy "users manage their own votes" on docs for all to authenticated
  using (col = 'votes' and id like '%\_' || auth.uid()::text)
  with check (col = 'votes' and id like '%\_' || auth.uid()::text);
create policy "admins do everything" on docs for all to authenticated
  using (is_admin()) with check (is_admin());

alter publication supabase_realtime add table docs;

-- Then make yourself admin (use the email you sign in with):
-- insert into admins values ('you@email.com');
