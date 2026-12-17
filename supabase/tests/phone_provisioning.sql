-- Dedicated test database only; this rolls back.
begin;
create temporary table phone_test as select gen_random_uuid() admin_id,gen_random_uuid() owner_id,gen_random_uuid() other_id,gen_random_uuid() member_id,gen_random_uuid() a,gen_random_uuid() b,gen_random_uuid() member_record;
grant select on phone_test to authenticated;
insert into auth.users(id,aud,role,phone,phone_confirmed_at) select admin_id,'authenticated','authenticated','919111111111',now() from phone_test union all select owner_id,'authenticated','authenticated','919222222222',now() from phone_test union all select other_id,'authenticated','authenticated','919333333333',now() from phone_test union all select member_id,'authenticated','authenticated','919444444444',now() from phone_test;
insert into public.businesses(id,name,category) select a,'Business A','library' from phone_test union all select b,'Business B','gym' from phone_test;
insert into public.profiles(id,full_name,role,business_id) select admin_id,'Admin','super_admin',null from phone_test union all select other_id,'Other','owner',b from phone_test;
insert into public.members(id,business_id,full_name) select member_record,a,'Member' from phone_test;
set local role authenticated;
select set_config('request.jwt.claim.sub',(select admin_id::text from phone_test),true);
select public.assign_owner_phone(a,'919222222222','Owner') from phone_test;
select set_config('request.jwt.claim.sub',(select other_id::text from phone_test),true);
do $$ begin begin perform public.assign_member_phone((select member_record from phone_test),'919444444444'); raise exception 'cross tenant accepted'; exception when insufficient_privilege then null; end; end $$;
select set_config('request.jwt.claim.sub',(select owner_id::text from phone_test),true);
select public.assign_member_phone(member_record,'919444444444') from phone_test;
do $$ begin if (select user_id from public.members where id=(select member_record from phone_test)) <> (select member_id from phone_test) then raise exception 'not linked'; end if; end $$;
rollback;
