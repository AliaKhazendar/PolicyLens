begin;
create index if not exists policy_evidence_analysis_verified_idx on public.policy_evidence(analysis_id, requires_verified_source);
create index if not exists analyses_application_id_idx on public.analyses(application_id);
alter function public.store_policy_analysis(text,text,text,jsonb,jsonb) set search_path = '';
commit;
