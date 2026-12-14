-- =====================================================================
-- Thai Talk, Better Work — Supabase schema (run once in SQL Editor)
-- Minimal personal data: employee code, nickname, ครับ/ค่ะ choice, avatar
-- emoji, hashed PIN, learning progress. No ID card, phone or email for staff.
-- Staff never touch tables directly: the app calls the functions below.
-- HR signs in with a Supabase Auth account listed in hr_admins.
-- =====================================================================
create extension if not exists pgcrypto with schema extensions;

-- ---------- tables ----------
create table if not exists public.employees (
  code            text primary key check (code ~ '^[0-9A-Za-z-]{3,20}$'),
  nickname        text not null check (char_length(nickname) between 1 and 30),
  gender          text not null check (gender in ('m','f')),
  avatar          text check (char_length(avatar) <= 16),
  pin_hash        text not null,
  failed_attempts int  not null default 0,
  locked_until    timestamptz,
  active          boolean not null default true,
  consent_at      timestamptz not null,
  created_at      timestamptz not null default now(),
  last_seen       timestamptz
);
create table if not exists public.sessions (
  token      uuid primary key default gen_random_uuid(),
  code       text not null references public.employees(code) on delete cascade,
  created_at timestamptz not null default now(),
  expires_at timestamptz not null default now() + interval '180 days'
);
create table if not exists public.progress (
  code          text primary key references public.employees(code) on delete cascade,
  xp            int  not null default 0,
  streak        int  not null default 0,
  days_active   int  not null default 0,
  lessons_done  int  not null default 0,
  missions_done int  not null default 0,
  speak_stars   int  not null default 0,
  state         jsonb not null default '{}'::jsonb,
  updated_at    timestamptz not null default now()
);
create table if not exists public.lesson_results (
  code       text not null references public.employees(code) on delete cascade,
  lesson     int  not null,
  score      int  not null,
  total      int  not null,
  done_date  date,
  updated_at timestamptz not null default now(),
  primary key (code, lesson)
);
create table if not exists public.hr_admins (
  user_id  uuid primary key,          -- auth.users.id of an HR account
  email    text,
  added_at timestamptz not null default now()
);

-- Row level security ON everywhere, no table policies: direct reads/writes are refused.
alter table public.employees      enable row level security;
alter table public.sessions       enable row level security;
alter table public.progress       enable row level security;
alter table public.lesson_results enable row level security;
alter table public.hr_admins      enable row level security;
revoke all on public.employees, public.sessions, public.progress, public.lesson_results, public.hr_admins from anon, authenticated;

-- ---------- helpers ----------
create or replace function public._streak(days jsonb) returns int
language plpgsql immutable set search_path = public as $$
declare d date := (now() at time zone 'Asia/Bangkok')::date; n int := 0; s text[];
begin
  if days is null or jsonb_typeof(days) <> 'array' then return 0; end if;
  select array_agg(x) into s from jsonb_array_elements_text(days) x;
  if s is null then return 0; end if;
  if not (d::text = any(s)) then d := d - 1; end if;
  while d::text = any(s) loop n := n + 1; d := d - 1; end loop;
  return n;
end $$;

create or replace function public._profile(e public.employees) returns jsonb
language sql stable set search_path = public as $$
  select jsonb_build_object('code',e.code,'nickname',e.nickname,'gender',e.gender,'avatar',e.avatar,'created_at',e.created_at)
$$;

create or replace function public.is_hr() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.hr_admins where user_id = auth.uid())
$$;

-- ---------- staff functions (called with the anon key) ----------
create or replace function public.register(p_code text, p_nickname text, p_gender text, p_avatar text, p_pin text, p_consent boolean)
returns jsonb language plpgsql security definer set search_path = public as $$
declare e public.employees; t uuid;
begin
  if not coalesce(p_consent,false) then return jsonb_build_object('error','consent'); end if;
  if p_pin !~ '^[0-9]{4}$' then return jsonb_build_object('error','pin'); end if;
  if p_code !~ '^[0-9A-Za-z-]{3,20}$' then return jsonb_build_object('error','code'); end if;
  if exists (select 1 from public.employees where code = p_code) then return jsonb_build_object('error','exists'); end if;
  insert into public.employees(code,nickname,gender,avatar,pin_hash,consent_at,last_seen)
    values (p_code, left(trim(p_nickname),30), p_gender, left(p_avatar,16), extensions.crypt(p_pin, extensions.gen_salt('bf')), now(), now())
    returning * into e;
  insert into public.progress(code) values (p_code);
  insert into public.sessions(code) values (p_code) returning token into t;
  return jsonb_build_object('token',t,'profile',public._profile(e),'state','{}'::jsonb);
end $$;

create or replace function public.login(p_code text, p_pin text)
returns jsonb language plpgsql security definer set search_path = public as $$
declare e public.employees; t uuid; st jsonb;
begin
  select * into e from public.employees where code = p_code;
  if not found then return jsonb_build_object('error','notfound'); end if;
  if not e.active then return jsonb_build_object('error','inactive'); end if;
  if e.locked_until is not null and e.locked_until > now() then
    return jsonb_build_object('error','locked','until',e.locked_until); end if;
  if e.pin_hash <> extensions.crypt(coalesce(p_pin,''), e.pin_hash) then
    update public.employees set failed_attempts = failed_attempts + 1,
      locked_until = case when failed_attempts + 1 >= 5 then now() + interval '15 minutes' else null end
      where code = p_code;
    return jsonb_build_object('error','pin');
  end if;
  update public.employees set failed_attempts = 0, locked_until = null, last_seen = now() where code = p_code;
  delete from public.sessions where code = p_code;   -- one phone per account: sign out any other phone
  insert into public.sessions(code) values (p_code) returning token into t;
  select state into st from public.progress where code = p_code;
  return jsonb_build_object('token',t,'profile',public._profile(e),'state',coalesce(st,'{}'::jsonb));
end $$;

create or replace function public.sync_progress(p_token uuid, p_state jsonb)
returns jsonb language plpgsql security definer set search_path = public as $$
declare c text; k text; v jsonb; stars int := 0;
begin
  select s.code into c from public.sessions s join public.employees e on e.code = s.code
    where s.token = p_token and s.expires_at > now() and e.active;
  if c is null then return jsonb_build_object('error','session'); end if;
  if p_state is null or pg_column_size(p_state) > 200000 then return jsonb_build_object('error','size'); end if;
  select coalesce(sum((value)::text::int),0) into stars
    from jsonb_each(coalesce(p_state->'speak','{}'::jsonb)) where jsonb_typeof(value) = 'number';
  insert into public.progress(code,xp,streak,days_active,lessons_done,missions_done,speak_stars,state,updated_at)
  values (c,
    greatest(0, coalesce((p_state->>'xp')::int,0)),
    public._streak(p_state->'days'),
    coalesce(jsonb_array_length(case when jsonb_typeof(p_state->'days')='array' then p_state->'days' end),0),
    (select count(*) from jsonb_object_keys(coalesce(p_state->'done','{}'::jsonb))),
    (select count(*) from jsonb_object_keys(coalesce(p_state->'missions','{}'::jsonb))),
    stars, p_state, now())
  on conflict (code) do update set xp=excluded.xp, streak=excluded.streak, days_active=excluded.days_active,
    lessons_done=excluded.lessons_done, missions_done=excluded.missions_done, speak_stars=excluded.speak_stars,
    state=excluded.state, updated_at=now();
  for k, v in select * from jsonb_each(coalesce(p_state->'done','{}'::jsonb)) loop
    if k ~ '^[0-9]{1,3}$' then
      insert into public.lesson_results(code,lesson,score,total,done_date,updated_at)
      values (c, k::int, coalesce((v->>'score')::int,0), coalesce((v->>'total')::int,0), nullif(v->>'date','')::date, now())
      on conflict (code,lesson) do update set score=greatest(public.lesson_results.score, excluded.score),
        total=excluded.total, done_date=coalesce(public.lesson_results.done_date, excluded.done_date), updated_at=now();
    end if;
  end loop;
  update public.employees set last_seen = now() where code = c;
  return jsonb_build_object('ok',true,'at',now());
end $$;

create or replace function public.logout(p_token uuid) returns void
language sql security definer set search_path = public as $$
  delete from public.sessions where token = p_token
$$;

-- ---------- HR functions (called after HR signs in) ----------
create or replace function public.hr_dashboard()
returns table(code text, nickname text, gender text, active boolean, created_at timestamptz, last_seen timestamptz,
  xp int, streak int, days_active int, lessons_done int, missions_done int, speak_stars int, avg_score numeric, locked boolean)
language plpgsql stable security definer set search_path = public as $$
begin
  if not public.is_hr() then raise exception 'not allowed'; end if;
  return query
    select e.code, e.nickname, e.gender, e.active, e.created_at, e.last_seen,
      coalesce(p.xp,0), coalesce(p.streak,0), coalesce(p.days_active,0), coalesce(p.lessons_done,0),
      coalesce(p.missions_done,0), coalesce(p.speak_stars,0),
      (select round(avg(r.score::numeric/nullif(r.total,0))*100,1) from public.lesson_results r where r.code = e.code),
      (e.locked_until is not null and e.locked_until > now())
    from public.employees e left join public.progress p on p.code = e.code
    order by e.code;
end $$;

create or replace function public.hr_lesson_results()
returns table(code text, nickname text, lesson int, score int, total int, done_date date)
language plpgsql stable security definer set search_path = public as $$
begin
  if not public.is_hr() then raise exception 'not allowed'; end if;
  return query select r.code, e.nickname, r.lesson, r.score, r.total, r.done_date
    from public.lesson_results r join public.employees e on e.code = r.code order by r.code, r.lesson;
end $$;

create or replace function public.hr_reset_pin(p_code text, p_pin text) returns jsonb
language plpgsql security definer set search_path = public as $$
begin
  if not public.is_hr() then raise exception 'not allowed'; end if;
  if p_pin !~ '^[0-9]{4}$' then return jsonb_build_object('error','pin'); end if;
  update public.employees set pin_hash = extensions.crypt(p_pin, extensions.gen_salt('bf')), failed_attempts = 0, locked_until = null where code = p_code;
  delete from public.sessions where code = p_code;
  return jsonb_build_object('ok', found);
end $$;

create or replace function public.hr_set_active(p_code text, p_active boolean) returns jsonb
language plpgsql security definer set search_path = public as $$
begin
  if not public.is_hr() then raise exception 'not allowed'; end if;
  update public.employees set active = p_active where code = p_code;
  if not p_active then delete from public.sessions where code = p_code; end if;
  return jsonb_build_object('ok', found);
end $$;

create or replace function public.hr_delete_employee(p_code text) returns jsonb
language plpgsql security definer set search_path = public as $$
begin
  if not public.is_hr() then raise exception 'not allowed'; end if;
  delete from public.employees where code = p_code;   -- cascades to sessions, progress, lesson_results
  return jsonb_build_object('ok', found);
end $$;

-- ---------- who may call what ----------
revoke execute on all functions in schema public from public, anon, authenticated;
grant execute on function public.register(text,text,text,text,text,boolean), public.login(text,text),
  public.sync_progress(uuid,jsonb), public.logout(uuid) to anon, authenticated;
grant execute on function public.is_hr(), public.hr_dashboard(), public.hr_lesson_results(),
  public.hr_reset_pin(text,text), public.hr_set_active(text,boolean), public.hr_delete_employee(text) to authenticated;

-- ---------- after creating the HR user in Authentication > Users, run (with that email): ----------
-- insert into public.hr_admins(user_id, email) select id, email from auth.users where email = 'hr@example.com';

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

-- =====================================================================
-- Pood Pen: update 04 — leaderboard (run once after 03-one-phone.sql)
-- Staff see their own rank among colleagues at the same store.
-- Only a signed-in staff member (valid session token) can read it.
-- It shows nickname + avatar + learning numbers. No employee code, no gender.
-- Anyone can hide their name (shown as "เพื่อนร่วมงาน" to others) with set_show_rank.
-- =====================================================================
alter table public.employees add column if not exists show_rank boolean not null default true;

create or replace function public.leaderboard(p_token uuid, p_period text default 'week')
returns jsonb language plpgsql stable security definer set search_path = public as $$
declare me text; since date; rows jsonb; mine jsonb; n int;
begin
  select s.code into me from public.sessions s join public.employees e on e.code = s.code
    where s.token = p_token and s.expires_at > now() and e.active;
  if me is null then return jsonb_build_object('error','session'); end if;
  since := case when p_period = 'week' then (now() at time zone 'Asia/Bangkok')::date - 6 else null end;

  with base as (
    select e.code, e.nickname, e.avatar, e.show_rank,
           coalesce(p.lessons_done,0) as lessons,
           coalesce(p.streak,0)       as streak,
           case when since is null then coalesce(p.xp,0)
                else coalesce((select sum(case when jsonb_typeof(v.value)='number' then (v.value)::text::int else 0 end)
                               from jsonb_each(coalesce(p.state->'dayxp','{}'::jsonb)) v
                               where v.key ~ '^\d{4}-\d{2}-\d{2}$' and v.key::date >= since),0) end as xp,
           (select round(100.0 * sum(r.score) / nullif(sum(r.total),0)) from public.lesson_results r where r.code = e.code) as accuracy
    from public.employees e left join public.progress p on p.code = e.code
    where e.active
  ), ranked as (
    select *, rank() over (order by xp desc, coalesce(accuracy,0) desc, lessons desc) as rnk from base
  )
  select jsonb_agg(jsonb_build_object(
           'rank', rnk,
           'name', case when code = me or show_rank then nickname else 'เพื่อนร่วมงาน' end,
           'avatar', case when code = me or show_rank then avatar else '🙂' end,
           'xp', xp, 'lessons', lessons, 'accuracy', accuracy, 'streak', streak,
           'me', code = me) order by rnk, nickname),
         count(*)
    into rows, n
  from ranked;

  select v.value into mine from jsonb_array_elements(coalesce(rows,'[]'::jsonb)) v where (v.value->>'me')::boolean limit 1;
  return jsonb_build_object(
    'period', case when since is null then 'all' else 'week' end,
    'total', n,
    'me', mine,
    'show_rank', (select show_rank from public.employees where code = me),
    'top', coalesce((select jsonb_agg(t.value) from (select v.value from jsonb_array_elements(coalesce(rows,'[]'::jsonb)) with ordinality v(value, i) order by i limit 20) t), '[]'::jsonb));
end $$;
revoke execute on function public.leaderboard(uuid, text) from public, anon, authenticated;
grant execute on function public.leaderboard(uuid, text) to anon, authenticated;

create or replace function public.set_show_rank(p_token uuid, p_show boolean)
returns jsonb language plpgsql security definer set search_path = public as $$
declare me text;
begin
  select s.code into me from public.sessions s join public.employees e on e.code = s.code
    where s.token = p_token and s.expires_at > now() and e.active;
  if me is null then return jsonb_build_object('error','session'); end if;
  update public.employees set show_rank = coalesce(p_show, true) where code = me;
  return jsonb_build_object('ok', true, 'show_rank', coalesce(p_show, true));
end $$;
revoke execute on function public.set_show_rank(uuid, boolean) from public, anon, authenticated;
grant execute on function public.set_show_rank(uuid, boolean) to anon, authenticated;
