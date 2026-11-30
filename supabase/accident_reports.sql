-- 📑 사고보고서 (대솔웹앱 전용, 11/30). 직원은 자기 것만, 관리자·마스터는 전체
create table if not exists public.accident_reports (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  report_id text,                 -- 연결된 고장(reports.id), 없으면 null
  accident_type text,             -- 갇힘·부상·파손·민원·기타
  site_name text,
  elevator text,
  occurred_at timestamptz,
  author_username text not null,  -- 작성자(로그인 계정 이름)
  author_position text,
  author_name text,
  author_phone text,
  where_text text, who_text text, what_text text, how_text text, why_text text,
  action_text text,
  managers jsonb not null default '[]'::jsonb,   -- 보수관리 책임자 [{title, position, name}] 최대 3
  reporter text,
  report_date date,
  note text
);
create index if not exists accident_reports_report_id_idx on public.accident_reports(report_id);
create index if not exists accident_reports_author_idx on public.accident_reports(author_username);
alter table public.accident_reports enable row level security;

create or replace function public.acc_me() returns text language sql stable security definer set search_path = public as $$
  select a.username from accounts a where a.id::text = split_part(auth.email(), '@', 1)
$$;
create or replace function public.acc_is_admin() returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from accounts a where a.id::text = split_part(auth.email(), '@', 1) and a.role in ('관리자','마스터'))
$$;

drop policy if exists acc_select on public.accident_reports;
drop policy if exists acc_insert on public.accident_reports;
drop policy if exists acc_update on public.accident_reports;
drop policy if exists acc_delete on public.accident_reports;
create policy acc_select on public.accident_reports for select to authenticated using (author_username = public.acc_me() or public.acc_is_admin());
create policy acc_insert on public.accident_reports for insert to authenticated with check (author_username = public.acc_me());
create policy acc_update on public.accident_reports for update to authenticated using (author_username = public.acc_me() or public.acc_is_admin()) with check (true);
create policy acc_delete on public.accident_reports for delete to authenticated using (author_username = public.acc_me() or public.acc_is_admin());
revoke all on public.accident_reports from anon;
grant select, insert, update, delete on public.accident_reports to authenticated;
revoke all on function public.acc_me() from anon;
revoke all on function public.acc_is_admin() from anon;
-- 고장(report_id) 목록 중 사고보고서가 있는 것만 돌려줌 (누가 썼는지·내용은 안 줌) — 11/30
create or replace function public.acc_reports_exist(p_ids text[])
returns setof text language sql stable security definer set search_path = public as $$
  select distinct report_id from accident_reports where report_id = any(p_ids) and auth.uid() is not null
$$;
revoke all on function public.acc_reports_exist(text[]) from public, anon;
grant execute on function public.acc_reports_exist(text[]) to authenticated;
-- 11/30 권한 변경: 사고보고서 편집 = 마스터·작성자, 삭제 = 마스터만 (보기는 그대로: 본인 or 관리자·마스터)
create or replace function public.acc_is_master() returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from accounts a where a.id::text = split_part(auth.email(), '@', 1) and a.role = '마스터')
$$;
revoke all on function public.acc_is_master() from anon;
drop policy if exists acc_update on public.accident_reports;
drop policy if exists acc_delete on public.accident_reports;
create policy acc_update on public.accident_reports for update to authenticated using (author_username = public.acc_me() or public.acc_is_master()) with check (true);
create policy acc_delete on public.accident_reports for delete to authenticated using (public.acc_is_master());
