alter table public.accident_reports add column if not exists elevator_no text;
update public.accident_reports a set elevator_no = e.elevator_number
from public.managed_sites m join public.site_elevators e on e.site_id = m.id
where m.site_name = a.site_name and (a.elevator_no is null or a.elevator_no !~ '^[0-9]{5,}')
  and (a.elevator = e.unit_name || coalesce(' - ' || e.installation_place, '') or split_part(a.elevator, ' - ', 1) = e.unit_name);
select site_name, elevator, elevator_no from public.accident_reports;
