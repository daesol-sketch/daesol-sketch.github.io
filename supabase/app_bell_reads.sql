-- 🔔 앱 종 알림 '확인함' 기록 (대솔웹앱 전용, 11/30)
create table if not exists public.app_bell_reads (
  id bigserial primary key,
  username text not null,
  kind text not null,
  ref_key text not null,
  read_at timestamptz not null default now(),
  unique (username, kind, ref_key)
);
alter table public.app_bell_reads enable row level security;
drop policy if exists app_bell_reads_own_select on public.app_bell_reads;
drop policy if exists app_bell_reads_own_insert on public.app_bell_reads;
drop policy if exists app_bell_reads_own_delete on public.app_bell_reads;
create policy app_bell_reads_own_select on public.app_bell_reads for select to authenticated
  using (username = (select a.username from accounts a where a.id::text = split_part(auth.email(), '@', 1)));
create policy app_bell_reads_own_insert on public.app_bell_reads for insert to authenticated
  with check (username = (select a.username from accounts a where a.id::text = split_part(auth.email(), '@', 1)));
create policy app_bell_reads_own_delete on public.app_bell_reads for delete to authenticated
  using (username = (select a.username from accounts a where a.id::text = split_part(auth.email(), '@', 1)));
revoke all on public.app_bell_reads from anon;
grant select, insert, delete on public.app_bell_reads to authenticated;
grant usage, select on sequence public.app_bell_reads_id_seq to authenticated;
