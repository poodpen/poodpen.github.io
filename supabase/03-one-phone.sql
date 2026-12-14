-- Thai Talk, Better Work: update 03 (run once)
-- One phone per account: signing in on a new phone signs the old phone out.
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
