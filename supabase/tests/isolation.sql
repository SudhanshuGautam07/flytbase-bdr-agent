-- Run only against an isolated test project as a database administrator.
-- Fixtures are transactional and rolled back; any failed assertion aborts the transaction.
begin;
create temporary table test_ids as select gen_random_uuid() a, gen_random_uuid() b, gen_random_uuid() owner_a, gen_random_uuid() owner_b, gen_random_uuid() member_a, gen_random_uuid() member_b;
grant select on test_ids to authenticated;
insert into auth.users (id,aud,role,email,encrypted_password) select owner_a,'authenticated','authenticated',owner_a::text || '@example.invalid','' from test_ids union all select owner_b,'authenticated','authenticated',owner_b::text || '@example.invalid','' from test_ids union all select member_a,'authenticated','authenticated',member_a::text || '@example.invalid','' from test_ids union all select member_b,'authenticated','authenticated',member_b::text || '@example.invalid','' from test_ids;
insert into public.businesses(id,name,category) select a,'Test library','library' from test_ids union all select b,'Test gym','gym' from test_ids;
insert into public.profiles(id,full_name,role,business_id) select owner_a,'Test owner A','owner',a from test_ids union all select owner_b,'Test owner B','owner',b from test_ids union all select member_a,'Test member A','member',a from test_ids union all select member_b,'Test member B','member',b from test_ids;
insert into public.members(business_id,user_id,full_name) select a,member_a,'Test member A' from test_ids union all select b,member_b,'Test member B' from test_ids;
set local role authenticated;
select set_config('request.jwt.claim.sub',(select owner_a::text from test_ids),true);
do $$ begin if (select count(*) from public.businesses) <> 1 or (select count(*) from public.members) <> 1 then raise exception 'owner isolation failed'; end if; end $$;
select set_config('request.jwt.claim.sub',(select member_a::text from test_ids),true);
do $$ begin if (select count(*) from public.members) <> 1 then raise exception 'member isolation failed'; end if; end $$;
insert into public.support_tickets(business_id,subject,description) select a,'Test issue','Test description' from test_ids;
select set_config('request.jwt.claim.sub',(select owner_b::text from test_ids),true);
do $$ begin if (select count(*) from public.support_tickets) <> 0 then raise exception 'ticket isolation failed'; end if; end $$;
select set_config('request.jwt.claim.sub',(select owner_a::text from test_ids),true);
do $$ begin if (select count(*) from public.support_tickets) <> 1 then raise exception 'owner cannot see ticket'; end if; end $$;
rollback;
-- Additional manual tests should cover column grants, forged identities, member-to-member privacy,
-- status controls, replies and suspended tenant access with both positive and negative cases.
