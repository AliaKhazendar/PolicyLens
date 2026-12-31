alter table public.analyses
  drop constraint if exists analyses_check;

alter table public.analyses
  add constraint analyses_check
  check (
    source_url is null
    or (
      source_type = 'url'
      and source_url ~* '^https?://[^/@?#[:space:]]+[.][^/@?#[:space:]]+(/[^?#[:space:]]*)?(\nhttps?://[^/@?#[:space:]]+[.][^/@?#[:space:]]+(/[^?#[:space:]]*)?)*$'
    )
  );
