-- =====================================================================
-- Thai Talk, Better Work: update 02 (run once after schema.sql)
-- 1) account_status(): the app asks "does this employee code have an account?"
--    It answers only yes/no: no name or other data comes back.
-- 2) staff_directory: a tidy, read-only list for HR in Table Editor
--    (employee code first, then name), not reachable with the anon key.
-- =====================================================================
create or replace function public.account_status(p_code text) returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  if p_code is null or p_code !~ '^[0-9A-Za-z-]{3,20}$' then return jsonb_build_object('error','code'); end if;
  return jsonb_build_object('exists', exists (select 1 from public.employees where code = p_code));
end $$;
revoke execute on function public.account_status(text) from public, anon, authenticated;
grant execute on function public.account_status(text) to anon, authenticated;

create or replace view public.staff_directory with (security_invoker = true) as
  select e.code                                   as employee_code,
         e.nickname                               as name,
         case e.gender when 'm' then 'ชาย (ครับ)' else 'หญิง (ค่ะ)' end as speaks_as,
         e.active,
         e.created_at                             as registered_at,
         e.last_seen                              as last_active,
         coalesce(p.lessons_done,0)               as lessons_done,
         coalesce(p.xp,0)                         as xp,
         coalesce(p.streak,0)                     as streak_days,
         coalesce(p.speak_stars,0)                as speak_stars
  from public.employees e left join public.progress p on p.code = e.code
  order by e.code;
revoke all on public.staff_directory from anon, authenticated;
