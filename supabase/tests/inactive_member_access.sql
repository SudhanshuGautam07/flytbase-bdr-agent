-- Dedicated test database only; rolls back all fixtures.
begin;
create temporary table status_test as select gen_random_uuid() biz,gen_random_uuid() owner_id,gen_random_uuid() member_id,gen_random_uuid() rec;
grant select on status_test to authenticated;
insert into auth.users(id,aud,role) select owner_id,'authenticated','authenticated' from status_test union all select member_id,'authenticated','authenticated' from status_test;
insert into public.businesses(id,name,category) select biz,'Status test','library' from status_test;
insert into public.profiles(id,full_name,role,business_id) select owner_id,'Owner','owner',biz from status_test union all select member_id,'Member','member',biz from status_test;
insert into public.members(id,business_id,user_id,full_name) select rec,biz,member_id,'Member' from status_test;
set local role authenticated;
select set_config('request.jwt.claim.sub',(select member_id::text from status_test),true);
do $$ begin if (select count(*) from public.businesses) <> 1 then raise exception 'active member denied'; end if; end $$;
insert into public.support_tickets(business_id,subject,description) select biz,'Help request','Test request' from status_test;
select set_config('request.jwt.claim.sub',(select owner_id::text from status_test),true);
update public.members set status='inactive' where id=(select rec from status_test);
select set_config('request.jwt.claim.sub',(select member_id::text from status_test),true);
do $$ begin if (select count(*) from public.businesses) <> 0 or (select count(*) from public.members) <> 0 or (select count(*) from public.support_tickets) <> 0 then raise exception 'inactive member still has tenant access'; end if; begin insert into public.support_tickets(business_id,subject,description) select biz,'Help request','Test request' from status_test; raise exception 'inactive member created ticket'; exception when insufficient_privilege then null; end; end $$;
select set_config('request.jwt.claim.sub',(select owner_id::text from status_test),true);
do $$ begin if (select count(*) from public.members) <> 1 or (select count(*) from public.support_tickets) <> 1 then raise exception 'owner lost access'; end if; end $$;
rollback;
