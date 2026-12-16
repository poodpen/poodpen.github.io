-- =====================================================================
-- Pood Pen: update 05 (run once after 04-leaderboard.sql)
-- 1) Allowed employee codes: HR pastes the 30–50 pilot codes on the HR page.
--    While the list is EMPTY anyone can still register (same as before).
--    Once it has codes, only those codes can create an account.
-- 2) hr_tests(): pre-test / post-test scores for the HR page.
-- 3) HR can list, save and delete employees from the HR page (delete already existed).
-- =====================================================================
create table if not exists public.allowed_codes (
  code     text primary key check (code ~ '^[0-9A-Za-z-]{3,20}$'),
  added_at timestamptz not null default now()
);
alter table public.allowed_codes enable row level security;
revoke all on public.allowed_codes from anon, authenticated;

create or replace function public._code_allowed(p_code text) returns boolean
language sql stable security definer set search_path = public as $$
  select not exists (select 1 from public.allowed_codes) or exists (select 1 from public.allowed_codes where upper(code) = upper(p_code))
$$;

-- register(): same as before + allow-list check
create or replace function public.register(p_code text, p_nickname text, p_gender text, p_avatar text, p_pin text, p_consent boolean)
returns jsonb language plpgsql security definer set search_path = public as $$
declare e public.employees; t uuid;
begin
  if not coalesce(p_consent,false) then return jsonb_build_object('error','consent'); end if;
  if p_pin !~ '^[0-9]{4}$' then return jsonb_build_object('error','pin'); end if;
  if p_code !~ '^[0-9A-Za-z-]{3,20}$' then return jsonb_build_object('error','code'); end if;
  if not public._code_allowed(p_code) then return jsonb_build_object('error','notallowed'); end if;
  if exists (select 1 from public.employees where code = p_code) then return jsonb_build_object('error','exists'); end if;
  insert into public.employees(code,nickname,gender,avatar,pin_hash,consent_at,last_seen)
    values (p_code, left(trim(p_nickname),30), p_gender, left(p_avatar,16), extensions.crypt(p_pin, extensions.gen_salt('bf')), now(), now())
    returning * into e;
  insert into public.progress(code) values (p_code);
  insert into public.sessions(code) values (p_code) returning token into t;
  return jsonb_build_object('token',t,'profile',public._profile(e),'state','{}'::jsonb);
end $$;

-- account_status(): also says when a code is not on the list (yes/no only, no personal data)
create or replace function public.account_status(p_code text) returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  if p_code is null or p_code !~ '^[0-9A-Za-z-]{3,20}$' then return jsonb_build_object('error','code'); end if;
  if exists (select 1 from public.employees where code = p_code) then return jsonb_build_object('exists', true); end if;
  if not public._code_allowed(p_code) then return jsonb_build_object('exists', false, 'error', 'notallowed'); end if;
  return jsonb_build_object('exists', false);
end $$;

create or replace function public.hr_allowed_codes() returns table(code text, added_at timestamptz, registered boolean)
language plpgsql stable security definer set search_path = public as $$
begin
  if not public.is_hr() then raise exception 'not allowed'; end if;
  return query select a.code, a.added_at, exists(select 1 from public.employees e where upper(e.code) = upper(a.code))
    from public.allowed_codes a order by a.code;
end $$;

-- replace the whole list with p_codes (an empty array turns the check off)
create or replace function public.hr_set_allowed_codes(p_codes text[]) returns jsonb
language plpgsql security definer set search_path = public as $$
declare n int;
begin
  if not public.is_hr() then raise exception 'not allowed'; end if;
  delete from public.allowed_codes where true;
  insert into public.allowed_codes(code)
    select distinct upper(trim(c)) from unnest(coalesce(p_codes,'{}')) c where trim(c) ~ '^[0-9A-Za-z-]{3,20}$'
    on conflict do nothing;
  select count(*) into n from public.allowed_codes;
  return jsonb_build_object('ok', true, 'count', n);
end $$;

create or replace function public.hr_tests() returns table(code text, pre_score int, pre_total int, pre_date date, post_score int, post_total int, post_date date)
language plpgsql stable security definer set search_path = public as $$
begin
  if not public.is_hr() then raise exception 'not allowed'; end if;
  return query select p.code,
      (p.state #>> '{tests,pre,score}')::int, (p.state #>> '{tests,pre,total}')::int, nullif(p.state #>> '{tests,pre,date}','')::date,
      (p.state #>> '{tests,post,score}')::int, (p.state #>> '{tests,post,total}')::int, nullif(p.state #>> '{tests,post,date}','')::date
    from public.progress p where p.state ? 'tests';
end $$;

revoke execute on function public._code_allowed(text), public.hr_allowed_codes(), public.hr_set_allowed_codes(text[]), public.hr_tests() from public, anon, authenticated;
grant execute on function public.register(text,text,text,text,text,boolean), public.account_status(text) to anon, authenticated;
grant execute on function public.hr_allowed_codes(), public.hr_set_allowed_codes(text[]), public.hr_tests() to authenticated;
