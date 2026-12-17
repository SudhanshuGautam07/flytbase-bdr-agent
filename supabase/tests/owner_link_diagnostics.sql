-- Dedicated test database only; all fixtures roll back.
begin;
create temporary table link_test as select gen_random_uuid() admin_id, gen_random_uuid() owner_id, gen_random_uuid() other_id, gen_random_uuid() business_id,gen_random_uuid() inactive_business;
create temporary table phones as select array_agg(phone order by phone) p from (select '919'||lpad(g::text,9,'0') phone from generate_series(1,100) g where not exists(select 1 from auth.users u where u.phone='919'||lpad(g::text,9,'0')) limit 3) x;
grant select on link_test,phones to authenticated;
insert into auth.users(id,aud,role,phone) select admin_id,'authenticated','authenticated',p[1] from link_test,phones union all select owner_id,'authenticated','authenticated',p[2] from link_test,phones union all select other_id,'authenticated','authenticated',null from link_test;
insert into public.profiles(id,full_name,role) select admin_id,'Test admin','super_admin' from link_test;
insert into public.businesses(id,name,category,status) select business_id,'Temporary diagnostic','library','active' from link_test union all select inactive_business,'Inactive diagnostic','gym','inactive' from link_test;
set local role authenticated;
select set_config('request.jwt.claim.sub',(select admin_id::text from link_test),true);
do $$begin begin perform public.assign_owner_phone((select business_id from link_test),(select p[3] from phones),'Test owner'); raise exception 'expected missing error'; exception when sqlstate 'P1001' then null; end; begin perform public.assign_owner_phone((select inactive_business from link_test),(select p[2] from phones),'Test owner'); raise exception 'expected inactive error'; exception when sqlstate 'P1003' then null; end; end$$;
select public.assign_owner_phone(business_id,p[2],'Temporary test') from link_test,phones;
do $$begin begin perform public.assign_owner_phone((select business_id from link_test),(select p[2] from phones),'Test owner'); raise exception 'expected assigned error'; exception when sqlstate 'P1002' then null; end; if not exists(select 1 from public.provisioning_audit a join link_test t on a.subject_id=t.owner_id and a.business_id=t.business_id and a.action='owner_assigned') then raise exception 'audit missing'; end if; end$$;
select set_config('request.jwt.claim.sub',(select owner_id::text from link_test),true);
do $$begin begin perform public.assign_owner_phone((select business_id from link_test),(select p[3] from phones),'Test owner'); raise exception 'unauthorized allowed'; exception when insufficient_privilege then null; end; end$$;
rollback;
