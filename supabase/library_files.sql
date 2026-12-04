-- 📚 자료실 (2026-12-04): PDF 보관. 보기 = 재직 직원 전부, 올리기·삭제·수정 = 관리자·마스터
-- 계약서(contracts)와 같은 구조. 파일은 비공개 보관함 'library'
create table if not exists public.library_files (
  id bigserial primary key,
  category text not null default '기타',
  file_name text not null,
  file_path text not null,
  file_size bigint,
  notes text,
  uploaded_by text,
  created_at timestamptz not null default now()
);
alter table public.library_files enable row level security;

drop policy if exists library_files_read on public.library_files;
create policy library_files_read on public.library_files for select to authenticated
  using (exists (select 1 from accounts a where a.id::text = split_part(auth.email(), '@', 1) and a.status = '재직'));

drop policy if exists library_files_admin_write on public.library_files;
create policy library_files_admin_write on public.library_files for all to authenticated
  using (exists (select 1 from accounts a where a.id::text = split_part(auth.email(), '@', 1) and a.role in ('관리자', '마스터')))
  with check (exists (select 1 from accounts a where a.id::text = split_part(auth.email(), '@', 1) and a.role in ('관리자', '마스터')));

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('library', 'library', false, 52428800, array['application/pdf'])
on conflict (id) do nothing;

drop policy if exists library_read on storage.objects;
create policy library_read on storage.objects for select to authenticated
  using (bucket_id = 'library' and exists (select 1 from accounts a where a.id::text = split_part(auth.email(), '@', 1) and a.status = '재직'));

drop policy if exists library_upload on storage.objects;
create policy library_upload on storage.objects for insert to authenticated
  with check (bucket_id = 'library' and exists (select 1 from accounts a where a.id::text = split_part(auth.email(), '@', 1) and a.role in ('관리자', '마스터')));

drop policy if exists library_delete on storage.objects;
create policy library_delete on storage.objects for delete to authenticated
  using (bucket_id = 'library' and exists (select 1 from accounts a where a.id::text = split_part(auth.email(), '@', 1) and a.role in ('관리자', '마스터')));

-- 12/4 소분류(기종): 메뉴얼·도면만 사용 (TAC/현대/오티스/ARD/CV/DY/MC1/MC2-Be/MHC2)
alter table public.library_files add column if not exists model text;
