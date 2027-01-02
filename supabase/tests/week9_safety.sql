-- Disposable local Supabase only, after migrations, with two synthetic accounts.
-- Run as database owner. No external service calls.
begin;
do $$
declare
  users uuid[];
  role_name text;
  signature text;
  label text := 'private-' || gen_random_uuid()::text;
  report uuid;
begin
  select array_agg(id) into users from
    (select id from auth.users where is_anonymous is false limit 2) u;
  if cardinality(users) is distinct from 2 then raise exception 'Need two test users'; end if;
  if to_regprocedure('public.store_policy_analysis(text,text,text,jsonb,jsonb)') is not null
    then raise exception 'Unsafe legacy RPC remains'; end if;
  foreach signature in array array[
    'public.reserve_policy_call(uuid,boolean)',
    'public.store_policy_analysis(uuid,text,text,text,jsonb,jsonb)'
  ] loop
    foreach role_name in array array['anon','authenticated'] loop
      if has_function_privilege(role_name,signature,'EXECUTE')
        then raise exception 'Client can execute %', signature; end if;
      if has_schema_privilege(role_name,'policylens_private','USAGE')
        then raise exception 'Private counters accessible'; end if;
    end loop;
    if not has_function_privilege('service_role',signature,'EXECUTE')
      then raise exception 'Trusted caller blocked'; end if;
  end loop;

  update policylens_private.provider_budget
    set shared_daily_limit = 7, user_daily_limit = 5, calls = 0;
  delete from policylens_private.user_budget where user_id = any(users);
  for i in 1..5 loop
    if public.reserve_policy_call(users[1],true) is distinct from 'OK'
      then raise exception 'Early user denial'; end if;
  end loop;
  if public.reserve_policy_call(users[1],true) is distinct from 'USER_LIMIT'
    then raise exception 'Sixth analysis accepted'; end if;
  if public.reserve_policy_call(users[1],false) is distinct from 'OK'
    then raise exception 'Continuation charged as new analysis'; end if;
  if public.reserve_policy_call(users[2],true) is distinct from 'OK'
    then raise exception 'User denial consumed shared budget'; end if;
  if public.reserve_policy_call(users[2],true) is distinct from 'SHARED_LIMIT'
    then raise exception 'Shared limit bypassed'; end if;
  if (select analyses from policylens_private.user_budget where user_id = users[2]) is distinct from 1
    then raise exception 'Shared denial charged user'; end if;
  update policylens_private.provider_budget set usage_day = usage_day - 1;
  update policylens_private.user_budget set usage_day = usage_day - 1 where user_id = users[1];
  if public.reserve_policy_call(users[1],true) is distinct from 'OK'
    then raise exception 'UTC rollover failed'; end if;

  report := public.store_policy_analysis(users[1],label,'privacy','text',
    '{"source_type":"text"}',
    '{"status":"success","analysis_summary":[{"position":0,"body_en":"Summary","body_ar":"ملخص"}],
      "report_sections":[{"position":0,"title_en":"Data","title_ar":"بيانات","body_en":"Email","body_ar":"بريد"}],
      "privacy_concerns":[],"policy_evidence":[],"issues":[],
      "decision_guidance":{"message_en":"Review","message_ar":"راجع"}}');
  if exists (select 1 from public.applications where name_en = label)
    then raise exception 'Private label entered catalog'; end if;
  perform set_config('test.week9_report',report::text,true);
  perform set_config('test.week9_first',users[1]::text,true);
  perform set_config('test.week9_second',users[2]::text,true);
end;
$$;

set local role authenticated;
do $$
declare
  report uuid := current_setting('test.week9_report')::uuid;
begin
  perform set_config('request.jwt.claims',json_build_object(
    'sub',current_setting('test.week9_first'),'role','authenticated','is_anonymous',false)::text,true);
  if not exists (select 1 from public.analyses where id = report and custom_application_name is not null)
    then raise exception 'Owner cannot read custom analysis'; end if;
  insert into public.saved_reports(analysis_id) values(report);
  perform set_config('request.jwt.claims',json_build_object(
    'sub',current_setting('test.week9_second'),'role','authenticated','is_anonymous',false)::text,true);
  if exists (select 1 from public.analyses where id = report)
    or exists (select 1 from public.saved_reports where analysis_id = report)
    then raise exception 'Cross-owner access'; end if;
end;
$$;
reset role;
rollback;
