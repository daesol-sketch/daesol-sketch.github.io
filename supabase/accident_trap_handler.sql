-- 12/1 사용자: 고장을 연결한 사고보고서는 그 고장 처리 직원(completion_handler)만 작성 (갇힘정지만이 아니라 전부)
create or replace function public.acc_trap_ok(p_report_id text, p_author text)
returns boolean language sql stable security definer set search_path = public as $$
  select not exists (
    select 1 from public.reports r
    where r.id = p_report_id
      and coalesce(r.completion_handler, '') <> '' and r.completion_handler <> coalesce(p_author, '')
  );
$$;
revoke all on function public.acc_trap_ok(text, text) from public, anon;
grant execute on function public.acc_trap_ok(text, text) to authenticated;
drop policy if exists acc_insert on public.accident_reports;
create policy acc_insert on public.accident_reports for insert to authenticated
  with check (author_username = public.acc_me() and public.acc_trap_ok(report_id, author_username));
drop policy if exists acc_update on public.accident_reports;
create policy acc_update on public.accident_reports for update to authenticated
  using (author_username = public.acc_me() or public.acc_is_master())
  with check (public.acc_trap_ok(report_id, author_username));
