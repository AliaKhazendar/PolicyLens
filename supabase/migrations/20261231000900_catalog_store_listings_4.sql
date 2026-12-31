-- Populate matching store listings. Preserve existing URLs.
begin;
update public.applications a
set app_store_url = coalesce(a.app_store_url, s.apple_url),
    google_play_url = coalesce(a.google_play_url, s.google_url)
from (values
  ('Lucky', null, 'https://play.google.com/store/apps/details?id=com.dsquares.lucky'),
  ('Orange Money Jordan', null, 'https://play.google.com/store/apps/details?id=com.orange.orangemoney_customer'),
  ('Dinarak', null, 'https://play.google.com/store/apps/details?id=dinarak.customer.com'),
  ('Thawani Pay', null, 'https://play.google.com/store/apps/details?id=om.thawani.thawaniApp')
) as s(name_en, apple_url, google_url)
where a.name_en = s.name_en
  and (a.app_store_url is null or a.google_play_url is null);
commit;

