begin;

alter table public.applications
  add column app_store_url text,
  add column google_play_url text;

-- A store link is a requested source. The resolved report source remains a URL.
alter table public.analyses
  drop constraint analyses_requested_source_check,
  add constraint analyses_requested_source_check
    check (requested_source in ('sample', 'url', 'text', 'store'));

commit;
