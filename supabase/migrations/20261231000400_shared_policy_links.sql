-- Additional official policy links, including shared consumer policies.
begin;
update public.applications a
set privacy_policy_url = coalesce(a.privacy_policy_url, p.privacy_url),
    terms_url = coalesce(a.terms_url, p.terms_url)
from (values
  ('Claude', 'https://www.anthropic.com/legal/privacy', 'https://www.anthropic.com/legal/consumer-terms'),
  ('Snapchat', 'https://values.snap.com/privacy/privacy-policy', 'https://www.snap.com/terms'),
  ('Epic Games Store', 'https://legal.epicgames.com/epicgames/privacy-policy', 'https://legal.epicgames.com/epicgames/tos'),
  ('Spotify', 'https://www.spotify.com/legal/privacy-policy/', 'https://www.spotify.com/legal/end-user-agreement/'),
  ('eBay', 'https://www.ebay.com/help/policies/member-behavior-policies/user-privacy-notice-privacy-policy', 'https://www.ebay.com/help/policies/member-behavior-policies/user-agreement?id=4259'),
  ('Microsoft Translator', 'https://privacy.microsoft.com/en-us/privacystatement', 'https://www.microsoft.com/en-us/servicesagreement'),
  ('Microsoft OneNote', 'https://privacy.microsoft.com/en-us/privacystatement', 'https://www.microsoft.com/en-us/servicesagreement'),
  ('Microsoft 365', 'https://privacy.microsoft.com/en-us/privacystatement', 'https://www.microsoft.com/en-us/servicesagreement'),
  ('Microsoft Azure', 'https://privacy.microsoft.com/en-us/privacystatement', 'https://www.microsoft.com/en-us/servicesagreement'),
  ('Outlook.com', 'https://privacy.microsoft.com/en-us/privacystatement', 'https://www.microsoft.com/en-us/servicesagreement'),
  ('Bing', 'https://privacy.microsoft.com/en-us/privacystatement', 'https://www.microsoft.com/en-us/servicesagreement'),
  ('Gmail', 'https://policies.google.com/privacy', 'https://policies.google.com/terms'),
  ('Google Keep', 'https://policies.google.com/privacy', 'https://policies.google.com/terms'),
  ('Google Translate', 'https://policies.google.com/privacy', 'https://policies.google.com/terms'),
  ('Google Search', 'https://policies.google.com/privacy', 'https://policies.google.com/terms'),
  ('Google Fit', 'https://policies.google.com/privacy', 'https://policies.google.com/terms'),
  ('Gemini', 'https://policies.google.com/privacy', 'https://policies.google.com/terms'),
  ('Apple Music', 'https://www.apple.com/legal/privacy/', 'https://www.apple.com/legal/internet-services/itunes/us/terms.html'),
  ('Apple TV+', 'https://www.apple.com/legal/privacy/', 'https://www.apple.com/legal/internet-services/itunes/us/terms.html'),
  ('MaxAB', 'https://maxab.ai/privacy-policy/', 'https://maxab.ai/terms-of-use/'),
  ('HyperPay', 'https://www.hyperpay.com/privacy-policy/', 'https://www.hyperpay.com/legal/terms')
) as p(name_en, privacy_url, terms_url)
where a.name_en = p.name_en and (a.privacy_policy_url is null or a.terms_url is null);
commit;

