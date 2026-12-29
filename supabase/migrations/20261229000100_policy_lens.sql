begin;

create table public.profiles (
  user_id uuid primary key default auth.uid() references auth.users(id) on delete cascade,
  display_name text check (length(btrim(display_name)) between 1 and 100),
  preferred_language text not null default 'en' check (preferred_language in ('en','ar'))
);

create table public.applications (
  id uuid primary key default gen_random_uuid(),
  name_en text not null unique,
  name_ar text not null,
  category_en text not null,
  category_ar text not null
);

insert into public.applications (name_en,name_ar,category_en,category_ar) values
  ('Facebook','فيسبوك','Social Media','التواصل الاجتماعي'),
  ('Instagram','إنستغرام','Social Media','التواصل الاجتماعي'),
  ('WhatsApp','واتساب','Communication','التواصل'),
  ('YouTube','يوتيوب','Entertainment','الترفيه'),
  ('TikTok','تيك توك','Entertainment','الترفيه'),
  ('Google','جوجل','Productivity','الإنتاجية'),
  ('Netflix','نتفليكس','Entertainment','الترفيه');

create table public.analyses (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  application_id uuid not null references public.applications(id) on delete restrict,
  policy_type text not null check (policy_type in ('privacy','terms')),
  requested_source text not null check (requested_source in ('sample','url','text')),
  source_type text not null check (source_type in ('sample','url','text')),
  source_url text check (source_url is null or source_type = 'url' and
    source_url ~* '^https?://[^/@?#[:space:]]+[.][^/@?#[:space:]]+(/[^?#[:space:]]*)?$'),
  status text not null default 'preparing'
    check (status in ('preparing','reviewing','opening','complete','failed')),
  language text not null check (language in ('en','ar')),
  verified boolean not null default false check (not verified or source_type <> 'sample'),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  -- Target for the conditional official-evidence foreign key.
  unique (id, verified)
);
create index analyses_history on public.analyses(user_id, created_at desc, id);
create index analyses_application on public.analyses(application_id);

create function public.guard_analysis_update() returns trigger
language plpgsql set search_path = '' as $$
begin
  if old.status in ('complete','failed') or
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
revoke execute on function public.guard_analysis_update() from public, anon, authenticated;
create trigger guard_analysis_update before update on public.analyses
for each row execute function public.guard_analysis_update();

create table public.analysis_summary (
  analysis_id uuid not null references public.analyses(id) on delete cascade,
  position integer not null check (position >= 0),
  body_en text not null, body_ar text not null,
  primary key (analysis_id, position)
);

create table public.report_sections (
  analysis_id uuid not null references public.analyses(id) on delete cascade,
  position integer not null check (position >= 0),
  title_en text not null, title_ar text not null,
  body_en text not null, body_ar text not null,
  primary key (analysis_id, position)
);

create table public.privacy_concerns (
  analysis_id uuid not null references public.analyses(id) on delete cascade,
  position integer not null check (position >= 0),
  priority smallint not null check (priority between 0 and 2),
  title_en text not null, title_ar text not null,
  explanation_en text not null, explanation_ar text not null,
  example_en text not null, example_ar text not null,
  precaution_en text not null, precaution_ar text not null,
  primary key (analysis_id, position)
);

create table public.policy_evidence (
  analysis_id uuid not null,
  concern_position integer not null,
  original_excerpt text check (original_excerpt ~ '[^[:space:]]'),
  source_location text not null check (source_location ~ '[^[:space:]]'),
  wording_en text not null, wording_ar text not null,
  matches_submitted_text boolean not null default false,
  -- True only when this exact excerpt was verified against an official source.
  verified boolean not null default false,
  requires_verified_source boolean generated always as (nullif(verified, false)) stored,
  check (original_excerpt is not null or not (matches_submitted_text or verified)),
  primary key (analysis_id, concern_position),
  -- MATCH SIMPLE skips the check for unverified evidence only. The concern
  -- foreign key below always enforces ownership and parent existence.
  foreign key (analysis_id, requires_verified_source)
    references public.analyses(id, verified) match simple on delete cascade,
  foreign key (analysis_id, concern_position)
    references public.privacy_concerns(analysis_id, position) on delete cascade
);

create table public.decision_guidance (
  analysis_id uuid primary key references public.analyses(id) on delete cascade,
  message_en text not null, message_ar text not null
);

create table public.saved_reports (
  analysis_id uuid primary key references public.analyses(id) on delete cascade,
  saved_at timestamptz not null default now()
);

-- Explicit grants override permissive project defaults, including TRUNCATE.
alter table public.profiles enable row level security;
alter table public.applications enable row level security;
alter table public.analyses enable row level security;
alter table public.analysis_summary enable row level security;
alter table public.report_sections enable row level security;
alter table public.privacy_concerns enable row level security;
alter table public.policy_evidence enable row level security;
alter table public.decision_guidance enable row level security;
alter table public.saved_reports enable row level security;
revoke all on public.profiles,
  public.applications,
  public.analyses,
  public.analysis_summary,
  public.report_sections,
  public.privacy_concerns,
  public.policy_evidence,
  public.decision_guidance,
  public.saved_reports
  from public, anon, authenticated;
grant select on public.profiles,
  public.applications,
  public.analyses,
  public.analysis_summary,
  public.report_sections,
  public.privacy_concerns,
  public.policy_evidence,
  public.decision_guidance,
  public.saved_reports
  to authenticated;
grant select on public.applications to anon;
grant insert, update(display_name, preferred_language) on public.profiles to authenticated;
grant insert(analysis_id), delete on public.saved_reports to authenticated;
grant select, insert, update, delete on public.applications, public.profiles,
  public.analyses, public.saved_reports to service_role;
grant select, insert, delete on public.analysis_summary, public.report_sections,
  public.privacy_concerns, public.policy_evidence, public.decision_guidance to service_role;

create policy browse on public.applications for select to anon, authenticated using (true);

-- Anonymous sign-ins also use the authenticated role. Require a permanent JWT.
create policy own_profile on public.profiles for all to authenticated
  using (user_id = (select auth.uid()) and (select auth.jwt()->>'is_anonymous') = 'false')
  with check (user_id = (select auth.uid()) and (select auth.jwt()->>'is_anonymous') = 'false');

create policy own_analysis on public.analyses for select to authenticated
  using (user_id = (select auth.uid()) and (select auth.jwt()->>'is_anonymous') = 'false');

-- Parent SELECT runs under the caller's analyses RLS.
create policy read_owned on public.analysis_summary for select to authenticated
  using (exists (select 1 from public.analyses a where a.id = analysis_id));
create policy read_owned on public.report_sections for select to authenticated
  using (exists (select 1 from public.analyses a where a.id = analysis_id));
create policy read_owned on public.privacy_concerns for select to authenticated
  using (exists (select 1 from public.analyses a where a.id = analysis_id));
create policy read_owned on public.policy_evidence for select to authenticated
  using (exists (select 1 from public.analyses a where a.id = analysis_id));
create policy read_owned on public.decision_guidance for select to authenticated
  using (exists (select 1 from public.analyses a where a.id = analysis_id));
create policy read_owned on public.saved_reports for select to authenticated
  using (exists (select 1 from public.analyses a where a.id = analysis_id));

create policy save_owned on public.saved_reports for insert to authenticated
  with check (exists (select 1 from public.analyses a
                      where a.id = analysis_id and a.status = 'complete'));
create policy unsave_owned on public.saved_reports for delete to authenticated
  using (exists (select 1 from public.analyses a where a.id = analysis_id));

commit;
