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
