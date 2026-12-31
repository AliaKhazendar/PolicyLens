begin;

alter table public.analyses
  drop constraint analyses_policy_type_check,
  add constraint analyses_policy_type_check
    check (policy_type in ('privacy', 'terms', 'both'));

commit;
