begin;

alter table public.applications
  add column privacy_policy_url text,
  add column terms_url text,
  add column created_at timestamptz not null default now(),
  add column updated_at timestamptz not null default now();

update public.applications a
set privacy_policy_url = p.privacy_url, terms_url = p.terms_url
from (values
  ('Facebook', 'https://privacycenter.instagram.com/policy/', 'https://www.facebook.com/legal/terms'),
  ('Instagram', 'https://privacycenter.instagram.com/policy/', 'https://help.instagram.com/581066165581870'),
  ('WhatsApp', 'https://www.whatsapp.com/legal/privacy-policy', 'https://www.whatsapp.com/legal/terms-of-service'),
  ('YouTube', 'https://policies.google.com/privacy', 'https://www.youtube.com/t/terms'),
  ('TikTok', 'https://www.tiktok.com/legal/page/row/privacy-policy/en', 'https://www.tiktok.com/legal/page/row/terms-of-service/en'),
  ('Google', 'https://policies.google.com/privacy', 'https://policies.google.com/terms'),
  ('Netflix', 'https://www.netflix.com/privacy', 'https://help.netflix.com/legal/termsofuse')
) as p(name_en, privacy_url, terms_url)
where a.name_en = p.name_en;

create function public.touch_application_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create trigger touch_application_updated_at
before update on public.applications
for each row execute function public.touch_application_updated_at();

commit;
