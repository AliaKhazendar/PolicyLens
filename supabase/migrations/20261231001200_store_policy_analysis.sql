
create function public.store_policy_analysis(
 p_application text, p_policy text, p_requested text, p_document jsonb, p_analysis jsonb
) returns uuid language plpgsql security definer set search_path = '' as $$
declare
 uid uuid := auth.uid();
 app_id uuid;
 aid uuid;
 item jsonb;
begin
 if uid is null then raise exception 'Sign in required'; end if;
 if p_analysis->>'status' not in ('success','partial') then raise exception 'Invalid status'; end if;
 select id into app_id from public.applications where lower(name_en)=lower(p_application) limit 1;
 if app_id is null then
   insert into public.applications(name_en,name_ar,category_en,category_ar)
   values(p_application,p_application,'Other','أخرى') on conflict(name_en) do nothing;
   select id into app_id from public.applications where name_en=p_application;
 end if;
 insert into public.analyses(user_id,application_id,policy_type,requested_source,source_type,
   source_url,status,language,verified,document_version,published_at,retrieved_at)
 values(uid,app_id,p_policy,p_requested,p_document->>'source_type',p_document->>'url',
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
revoke all on function public.store_policy_analysis(text,text,text,jsonb,jsonb) from public, anon, authenticated;
grant execute on function public.store_policy_analysis(text,text,text,jsonb,jsonb) to authenticated;
