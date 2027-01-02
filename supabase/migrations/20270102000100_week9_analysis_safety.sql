begin;

-- One shared lock per reservation. No lock is held during provider I/O.
create schema policylens_private;
revoke all on schema policylens_private from public, anon, authenticated, service_role;
create table policylens_private.provider_budget (
  singleton boolean primary key default true check (singleton),
  user_daily_limit integer not null default 5 check (user_daily_limit >= 0),
  shared_daily_limit integer not null default 100 check (shared_daily_limit >= 0),
  usage_day date not null default ((now() at time zone 'UTC')::date),
  calls integer not null default 0 check (calls >= 0)
);
insert into policylens_private.provider_budget default values;
create table policylens_private.user_budget (
  user_id uuid primary key references auth.users(id) on delete cascade,
  usage_day date not null,
  analyses integer not null check (analyses >= 0)
);
revoke all on all tables in schema policylens_private from public, anon, authenticated, service_role;

-- Only the Edge handler decides which outbound call starts a new analysis.
create function public.reserve_policy_call(p_user_id uuid, p_first_call boolean)
returns text language plpgsql security definer set search_path = '' as $$
declare
  budget policylens_private.provider_budget%rowtype;
  today date;
  used integer;
begin
  if p_first_call is null or not exists (
    select 1 from auth.users where id = p_user_id and is_anonymous is false
  ) then
    raise exception 'Authenticated user required';
  end if;
  select * into strict budget from policylens_private.provider_budget
    where singleton for update;
  today := (clock_timestamp() at time zone 'UTC')::date;
  if budget.usage_day <> today then budget.calls := 0; end if;
  if budget.calls >= budget.shared_daily_limit then return 'SHARED_LIMIT'; end if;

  if p_first_call then
    select analyses into used from policylens_private.user_budget
      where user_id = p_user_id and usage_day = today;
    if coalesce(used, 0) >= budget.user_daily_limit then return 'USER_LIMIT'; end if;
    insert into policylens_private.user_budget(user_id, usage_day, analyses)
      values (p_user_id, today, coalesce(used, 0) + 1)
      on conflict (user_id) do update
        set usage_day = excluded.usage_day, analyses = excluded.analyses;
  end if;

  update policylens_private.provider_budget set usage_day = today, calls = budget.calls + 1
    where singleton;
  return 'OK';
end;
$$;
revoke all on function public.reserve_policy_call(uuid,boolean) from public, anon, authenticated;
grant execute on function public.reserve_policy_call(uuid,boolean) to service_role;

-- Replace the caller-controlled definer path, including its old signature.
drop function public.store_policy_analysis(text,text,text,jsonb,jsonb);
alter table public.analyses
  alter column application_id drop not null,
  add column custom_application_name text,
  add constraint analysis_application_identity check (
    (application_id is not null and custom_application_name is null) or
    (application_id is null and custom_application_name is not null
      and length(btrim(custom_application_name)) between 1 and 200)
  );

create function public.store_policy_analysis(
 p_user_id uuid, p_application text, p_policy text, p_requested text, p_document jsonb, p_analysis jsonb
) returns uuid language plpgsql security definer set search_path = '' as $$
declare
 app_id uuid;
 aid uuid;
 item jsonb;
begin
 if not exists (select 1 from auth.users where id = p_user_id and is_anonymous is false)
 then raise exception 'Authenticated user required'; end if;
 if (p_analysis->>'status') is null or p_analysis->>'status' not in ('success','partial')
 then raise exception 'Invalid status'; end if;
 select id into app_id from public.applications where lower(name_en)=lower(p_application) limit 1;
 insert into public.analyses(user_id,application_id,custom_application_name,policy_type,requested_source,source_type,
   source_url,status,language,verified,document_version,published_at,retrieved_at)
 values(p_user_id,app_id,case when app_id is null then p_application end,p_policy,p_requested,p_document->>'source_type',p_document->>'url',
   'reviewing','en',false,p_document->>'version',(p_document->>'published_at')::date,
   (p_document->>'retrieved_at')::timestamptz) returning id into aid;
 for item in select value from jsonb_array_elements(p_analysis->'analysis_summary') loop
   insert into public.analysis_summary values(aid,(item->>'position')::int,item->>'body_en',item->>'body_ar');
 end loop;
 for item in select value from jsonb_array_elements(p_analysis->'report_sections') loop
   insert into public.report_sections values(aid,(item->>'position')::int,item->>'title_en',item->>'title_ar',item->>'body_en',item->>'body_ar');
 end loop;
 for item in select value from jsonb_array_elements(p_analysis->'privacy_concerns') loop
   insert into public.privacy_concerns values(aid,(item->>'position')::int,(item->>'priority')::int,
     item->>'title_en',item->>'title_ar',item->>'explanation_en',item->>'explanation_ar',
     item->>'example_en',item->>'example_ar',item->>'precaution_en',item->>'precaution_ar');
 end loop;
 for item in select value from jsonb_array_elements(p_analysis->'policy_evidence') loop
   insert into public.policy_evidence(analysis_id,concern_position,original_excerpt,source_location,
     wording_en,wording_ar,matches_submitted_text,verified)
   values(aid,(item->>'concern_position')::int,item->>'original_excerpt',item->>'source_location',
     item->>'wording_en',item->>'wording_ar',true,false);
 end loop;
 if p_analysis->'decision_guidance' is not null and p_analysis->'decision_guidance' <> 'null'::jsonb then
   item := p_analysis->'decision_guidance';
   insert into public.decision_guidance values(aid,item->>'message_en',item->>'message_ar');
 end if;
 insert into public.analysis_issues(analysis_id,position,code,message_en,message_ar)
 select aid,(ordinality-1)::int,value->>'code',value->>'message_en',value->>'message_ar'
 from jsonb_array_elements(p_analysis->'issues') with ordinality;
 update public.analyses set status=case when p_analysis->>'status'='success' then 'complete' else 'partial' end where id=aid;
 return aid;
end;
$$;

revoke all on function public.store_policy_analysis(uuid,text,text,text,jsonb,jsonb) from public, anon, authenticated;
grant execute on function public.store_policy_analysis(uuid,text,text,text,jsonb,jsonb) to service_role;
commit;
