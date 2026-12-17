-- More actionable, admin-only provisioning errors, without exposing phone data.
-- This does not verify ownership of the phone number.
create or replace function public.assign_owner_phone(target_business uuid, target_phone text, target_name text)
returns void language plpgsql security definer set search_path = '' as $$
declare target_user uuid;
begin
 if not public.is_platform_admin() then raise exception 'Not authorized' using errcode='42501'; end if;
 if target_name is null or char_length(trim(target_name)) not between 1 and 120 or target_phone is null or target_phone !~ '^91[6-9][0-9]{9}$' then raise exception 'Invalid input' using errcode='22023'; end if;
 if not exists (select 1 from public.businesses where id=target_business and status='active') then raise exception 'Business unavailable' using errcode='P1003'; end if;
 select u.id into target_user from auth.users u where u.phone=target_phone;
 if target_user is null then raise exception 'Account not found' using errcode='P1001'; end if;
 if exists (select 1 from public.profiles where id=target_user) then raise exception 'Account already assigned' using errcode='P1002'; end if;
 insert into public.profiles(id,full_name,role,business_id) values (target_user,trim(target_name),'owner',target_business);
 insert into public.provisioning_audit(actor_id,subject_id,business_id,action) values ((select auth.uid()),target_user,target_business,'owner_assigned');
end $$;
