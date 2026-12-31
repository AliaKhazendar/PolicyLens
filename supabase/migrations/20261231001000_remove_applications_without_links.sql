begin;

with deleted as (
  delete from public.applications
  where nullif(btrim(privacy_policy_url), '') is null
    and nullif(btrim(terms_url), '') is null
    and nullif(btrim(app_store_url), '') is null
    and nullif(btrim(google_play_url), '') is null
  returning id
)
select count(*) as removed from deleted;

commit;
