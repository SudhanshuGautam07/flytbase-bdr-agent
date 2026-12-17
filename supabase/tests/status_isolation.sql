-- Run only against an isolated test project as a database administrator.
-- All fixtures are rolled back on success. A failure aborts the transaction.
begin;
create temporary table test_ids as select gen_random_uuid() a, gen_random_uuid() b, gen_random_uuid() owner_a, gen_random_uuid() owner_b, gen_random_uuid() member_a, gen_random_uuid() admin_id;
grant select on test_ids to authenticated;
insert into auth.users (id,aud,role,email,encrypted_password) select owner_a,'authenticated','authenticated',owner_a::text || '@example.invalid','' from test_ids union all select owner_b,'authenticated','authenticated',owner_b::text || '@example.invalid','' from test_ids union all select member_a,'authenticated','authenticated',member_a::text || '@example.invalid','' from test_ids union all select admin_id,'authenticated','authenticated',admin_id::text || '@example.invalid','' from test_ids;
insert into public.businesses(id,name,category) select a,'Test library','library' from test_ids union all select b,'Test gym','gym' from test_ids;
insert into public.profiles(id,full_name,role,business_id) select owner_a,'Test owner A','owner',a from test_ids union all select owner_b,'Test owner B','owner',b from test_ids union all select member_a,'Test member A','member',a from test_ids union all select admin_id,'Test admin','super_admin',null from test_ids;
insert into public.members(business_id,user_id,full_name) select a,member_a,'Test member A' from test_ids;
set local role authenticated;
select set_config('request.jwt.claim.sub',(select owner_b::text from test_ids),true);
do $$ declare changed integer; begin update public.members set status='inactive' where business_id=(select a from test_ids); get diagnostics changed = row_count; if changed <> 0 then raise exception 'cross tenant update succeeded'; end if; end $$;
select set_config('request.jwt.claim.sub',(select owner_a::text from test_ids),true);
do $$ declare changed integer; begin update public.members set status='inactive' where business_id=(select a from test_ids); get diagnostics changed = row_count; if changed <> 1 then raise exception 'owner update failed'; end if; end $$;
select set_config('request.jwt.claim.sub',(select admin_id::text from test_ids),true);
update public.businesses set status='suspended' where id=(select a from test_ids);
select set_config('request.jwt.claim.sub',(select owner_a::text from test_ids),true);
do $$ begin if (select count(*) from public.members) <> 0 or (select count(*) from public.businesses) <> 0 then raise exception 'suspension isolation failed'; end if; end $$;
rollback;
