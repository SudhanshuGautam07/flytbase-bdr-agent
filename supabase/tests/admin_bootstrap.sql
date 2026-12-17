-- Dedicated test database only; this rolls back.
begin;
create temporary table bootstrap_test as select gen_random_uuid() a, gen_random_uuid() b;
grant select on bootstrap_test to authenticated;
insert into auth.users(id,aud,role,phone,phone_confirmed_at) select a,'authenticated','authenticated','919111111111',now() from bootstrap_test union all select b,'authenticated','authenticated','919222222222',now() from bootstrap_test;
insert into public.admin_bootstrap(code_hash,expires_at) values(extensions.digest(repeat('a',64),'sha256'),now()+interval '1 hour');
set local role authenticated;
select set_config('request.jwt.claim.sub',(select a::text from bootstrap_test),true);
do $$ begin begin perform public.claim_initial_admin(repeat('b',64),'Admin'); raise exception 'bad code accepted'; exception when insufficient_privilege then null; end; end $$;
select public.claim_initial_admin(repeat('a',64),'Admin');
select set_config('request.jwt.claim.sub',(select b::text from bootstrap_test),true);
do $$ begin begin perform public.claim_initial_admin(repeat('a',64),'Second'); raise exception 'code reused'; exception when insufficient_privilege then null; end; end $$;
reset role;
do $$ begin if (select count(*) from public.profiles where role='super_admin') <> 1 or not exists(select 1 from public.admin_bootstrap where consumed_at is not null and consumed_by=(select a from bootstrap_test)) then raise exception 'claim failed'; end if; end $$;
rollback;
