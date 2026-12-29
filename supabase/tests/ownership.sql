-- Run as postgres in a disposable test project with two permanent test users.
begin;
do $$
declare
  users uuid[];
  app uuid;
  report uuid;
begin
  select array_agg(id) into users from
    (select id from auth.users where is_anonymous is false order by id limit 2) u;
  if cardinality(users) is distinct from 2 then raise exception 'Need two accounts'; end if;
  select id into strict app from public.applications where name_en = 'Facebook';
  for i in 1..3 loop
    perform set_config('test.user'||i, users[least(i,2)]::text, true);
    insert into public.analyses(user_id,application_id,policy_type,requested_source,source_type,language)
      values(users[least(i,2)],app,'privacy','url','sample','en') returning id into report;
    perform set_config('test.report'||i, report::text, true);
    insert into public.analysis_summary values(report,0,'summary','s');
    insert into public.report_sections values(report,0,'title','t','body','b');
    insert into public.privacy_concerns values(report,i,0,'title','t','why','w','example','e','tip','p');
    insert into public.policy_evidence(analysis_id,concern_position,source_location,wording_en,wording_ar)
      values(report,i,'Demo section 1','example','e');
    insert into public.decision_guidance values(report,'tip','t');
    update public.analyses set status='complete' where id=report;
  end loop;
  begin
    insert into public.policy_evidence(analysis_id,concern_position,source_location,wording_en,wording_ar)
      values(report,1,'Demo section 1','wrong','x');
    raise exception 'Mixed concern accepted';
  exception when foreign_key_violation then null;
  end;
  begin
    update public.policy_evidence set original_excerpt='Example', verified=true
      where analysis_id=report;
    raise exception 'Official sample evidence accepted';
  exception when foreign_key_violation then null;
  end;
  begin
    update public.policy_evidence set source_location=' ' where analysis_id=report;
    raise exception 'Blank location accepted';
  exception when check_violation then null;
  end;
  begin
    update public.policy_evidence set matches_submitted_text=true where analysis_id=report;
    raise exception 'Match without original accepted';
  exception when check_violation then null;
  end;

  -- An exact match against a paste does not establish official provenance.
  insert into public.analyses(user_id,application_id,policy_type,requested_source,source_type,language)
    values(users[1],app,'privacy','text','text','en') returning id into report;
  insert into public.privacy_concerns values(report,0,1,'title','t','why','w','example','e','tip','p');
  insert into public.policy_evidence(analysis_id,concern_position,original_excerpt,source_location,
                                     wording_en,wording_ar,matches_submitted_text)
    values(report,0,E' Exact  wording.\n','Retention, paragraph 2','Translation','t',true);
  if not exists(select from public.policy_evidence where analysis_id=report
                and original_excerpt=E' Exact  wording.\n' and matches_submitted_text and not verified)
  then raise exception 'Excerpt changed or match promoted'; end if;
  begin
    update public.policy_evidence set verified=true where analysis_id=report;
    raise exception 'Unverified source accepted';
  exception when foreign_key_violation then null;
  end;
  update public.analyses set verified=true where id=report;
  update public.policy_evidence set verified=true where analysis_id=report;
  begin
    update public.analyses set verified=false where id=report;
    raise exception 'Official evidence survived source downgrade';
  exception when foreign_key_violation then null;
  end;
  delete from public.analyses where id=report;
end $$;

set local role authenticated;
do $$
declare
  a uuid := current_setting('test.report1')::uuid;
  b uuid := current_setting('test.report2')::uuid;
  c uuid := current_setting('test.report3')::uuid;
  t text;
  n integer;
begin
  for i in 1..3 loop
    -- Third pass deliberately reuses a permanent owner's sub with a guest claim.
    perform set_config('request.jwt.claims', json_build_object(
      'sub',current_setting('test.user'||i),'role','authenticated','is_anonymous',i=3)::text,true);
    if i=1 then
      insert into public.saved_reports(analysis_id) values(a);
      begin
        insert into public.saved_reports(analysis_id) values(b);
        raise exception 'Foreign save accepted';
      exception when insufficient_privilege then null;
      end;
      begin
        insert into public.profiles(user_id) values(current_setting('test.user2')::uuid);
        raise exception 'Spoofed profile accepted';
      exception when insufficient_privilege then null;
      end;
      begin
        insert into public.analyses(user_id,application_id,policy_type,requested_source,source_type,language)
          select current_setting('test.user2')::uuid,application_id,'privacy','text','text','ar'
          from public.analyses where id=a;
        raise exception 'Spoofed analysis accepted';
      exception when insufficient_privilege then null;
      end;
      begin
        update public.analyses set verified=true where id=a;
        raise exception 'Client update allowed';
      exception when insufficient_privilege then null;
      end;
      begin
        update public.policy_evidence set original_excerpt='forged' where analysis_id=a;
        raise exception 'Client evidence edit allowed';
      exception when insufficient_privilege then null;
      end;
      begin
        insert into public.decision_guidance values(b,'fake','fake');
        raise exception 'Client result write allowed';
      exception when insufficient_privilege then null;
      end;
    elsif i=2 then
      delete from public.saved_reports where analysis_id=a;
      if found then raise exception 'Foreign removal'; end if;
      insert into public.saved_reports(analysis_id) values(b),(c);
    end if;
    foreach t in array array['analyses','analysis_summary','report_sections','privacy_concerns',
                             'policy_evidence','decision_guidance','saved_reports'] loop
      execute format('select count(*) from public.%I where %I = any($1)', t,
        case when t='analyses' then 'id' else 'analysis_id' end) into n using array[a,b,c];
      if n <> (case when i=3 then 0 else i end) then
        raise exception 'Unexpected visibility % pass % count %',t,i,n;
      end if;
      execute format('select count(*) from public.%I where %I = any($1)', t,
        case when t='analyses' then 'id' else 'analysis_id' end) into n
        using case when i=1 then array[b,c] else array[a] end;
      if n <> 0 then raise exception 'Foreign rows visible in %',t; end if;
    end loop;
  end loop;
end $$;

set local role anon;
do $$
begin
  perform 1 from public.applications;
  begin
    perform 1 from public.analyses;
    raise exception 'Anonymous read allowed';
  exception when insufficient_privilege then null;
  end;
end $$;
reset role;
delete from public.analyses where id=current_setting('test.report1')::uuid;
do $$
begin
  if exists(select from public.saved_reports where analysis_id=current_setting('test.report1')::uuid)
    or exists(select from public.policy_evidence where analysis_id=current_setting('test.report1')::uuid)
  then raise exception 'Cascade failed'; end if;
end $$;
rollback;
