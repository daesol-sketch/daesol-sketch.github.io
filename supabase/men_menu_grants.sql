-- 12/18 메뉴 권한 체크표: 마스터가 직원에게 메뉴를 "보기만" 추가로 줌
-- 부장님 met 권한(accounts.permissions, permission_groups)과 별개. 기존 규칙은 건드리지 않고 읽기 규칙만 추가.
create table if not exists public.men_menu_grants (
  account_id bigint not null references public.accounts(id) on delete cascade,
  menu text not null check (menu in ('sites', 'holiday', 'contracts', 'stats', 'manual_admin')),
  granted_by text,
  created_at timestamptz not null default now(),
  primary key (account_id, menu)
);
alter table public.men_menu_grants enable row level security;

-- 로그인한 본인(재직)에게 이 메뉴가 체크돼 있나
create or replace function public.men_has_menu(m text) returns boolean
language sql stable security definer set search_path to 'public' as $$
  select exists (
    select 1 from men_menu_grants g join accounts a on a.id = g.account_id
    where a.id::text = split_part(auth.email(), '@', 1) and a.status = '재직' and g.menu = m)
$$;

drop policy if exists men_grants_read on public.men_menu_grants;
drop policy if exists men_grants_insert on public.men_menu_grants;
drop policy if exists men_grants_delete on public.men_menu_grants;
create policy men_grants_read on public.men_menu_grants for select to authenticated
  using (account_id::text = split_part(auth.email(), '@', 1) or public.acc_is_master());
create policy men_grants_insert on public.men_menu_grants for insert to authenticated
  with check (public.acc_is_master());
create policy men_grants_delete on public.men_menu_grants for delete to authenticated
  using (public.acc_is_master());

-- 체크받은 직원: 읽기만 (쓰기 규칙은 그대로 관리자·마스터만)
drop policy if exists contracts_grant_read on public.contracts;
create policy contracts_grant_read on public.contracts for select to authenticated using (public.men_has_menu('contracts'));
drop policy if exists contracts_grant_read on storage.objects;
create policy contracts_grant_read on storage.objects for select to authenticated using (bucket_id = 'contracts' and public.men_has_menu('contracts'));
drop policy if exists app_access_logs_grant_read on public.app_access_logs;
create policy app_access_logs_grant_read on public.app_access_logs for select to authenticated using (public.men_has_menu('stats'));
drop policy if exists app_menu_logs_grant_read on public.app_menu_logs;
create policy app_menu_logs_grant_read on public.app_menu_logs for select to authenticated using (public.men_has_menu('stats'));

-- 12/18 추가: 검사일정 올리기(insp_upload, 표가 원래 전원 쓰기 열려 있어 서버 규칙 불필요) · 자료실 올리기(lib_upload, 올리기만 — 지우기·고치기는 관리자·마스터 그대로)
alter table public.men_menu_grants drop constraint if exists men_menu_grants_menu_check;
alter table public.men_menu_grants add constraint men_menu_grants_menu_check
  check (menu in ('sites', 'holiday', 'contracts', 'stats', 'manual_admin', 'insp_upload', 'lib_upload'));
drop policy if exists library_files_grant_insert on public.library_files;
create policy library_files_grant_insert on public.library_files for insert to authenticated with check (public.men_has_menu('lib_upload'));
drop policy if exists library_grant_upload on storage.objects;
create policy library_grant_upload on storage.objects for insert to authenticated with check (bucket_id = 'library' and public.men_has_menu('lib_upload'));
