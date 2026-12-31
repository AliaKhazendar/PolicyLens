begin;

-- A partial response is a finished result with usable findings and issues.
alter table public.analyses drop constraint analyses_status_check,
  add constraint analyses_status_check
    check (status in ('preparing','reviewing','opening','complete','partial','failed')),
  add column document_version text,
  add column published_at date,
  add column retrieved_at timestamptz;

create or replace function public.guard_analysis_update() returns trigger
language plpgsql set search_path = '' as $$
begin
  if old.status in ('complete','partial','failed') or
     (new.id,new.user_id,new.application_id,new.policy_type,new.requested_source,new.created_at)
     is distinct from
     (old.id,old.user_id,old.application_id,old.policy_type,old.requested_source,old.created_at)
  then
    raise exception 'Cannot replace a request or edit a finished analysis';
  end if;
  new.updated_at := clock_timestamp();
  return new;
end;
$$;

create table public.analysis_issues (
  analysis_id uuid not null references public.analyses(id) on delete cascade,
  position integer not null check (position >= 0),
  code text not null check (code in (
    'INVALID_SOURCE','POLICY_NOT_FOUND','SOURCE_UNRELATED','FETCH_FAILED',
    'EMPTY_POLICY','INSUFFICIENT_POLICY','ANALYSIS_FAILED',
    'INVALID_MODEL_OUTPUT','RATE_LIMITED'
  )),
  message_en text not null check (length(btrim(message_en)) > 0),
  message_ar text not null check (length(btrim(message_ar)) > 0),
  primary key (analysis_id, position)
);

alter table public.analysis_issues enable row level security;
revoke all on public.analysis_issues from public, anon, authenticated;
grant select on public.analysis_issues to authenticated;
grant select, insert, delete on public.analysis_issues to service_role;
create policy read_owned on public.analysis_issues for select to authenticated
  using (exists (select 1 from public.analyses a where a.id = analysis_id));

-- Partial reports can also be saved as snapshots.
drop policy save_owned on public.saved_reports;
create policy save_owned on public.saved_reports for insert to authenticated
  with check (exists (select 1 from public.analyses a
                      where a.id = analysis_id and a.status in ('complete','partial')));

commit;
