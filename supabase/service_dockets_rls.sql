-- 📝 서비스다켓 서버 권한 (11/30): 보기 = 로그인 전 직원, 쓰기 = 본인 이름으로만, 편집 = 마스터·만든 사람(created_by), 삭제 = 마스터
drop policy if exists "authenticated full access" on public.service_dockets;
drop policy if exists dk_select on public.service_dockets;
drop policy if exists dk_insert on public.service_dockets;
drop policy if exists dk_update on public.service_dockets;
drop policy if exists dk_delete on public.service_dockets;
create policy dk_select on public.service_dockets for select to authenticated using (true);
create policy dk_insert on public.service_dockets for insert to authenticated with check (created_by = public.acc_me());
create policy dk_update on public.service_dockets for update to authenticated using (created_by = public.acc_me() or public.acc_is_master()) with check (true);
create policy dk_delete on public.service_dockets for delete to authenticated using (public.acc_is_master());
revoke all on public.service_dockets from anon;
