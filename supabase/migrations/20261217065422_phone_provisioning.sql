-- Phone ownership is NOT verified. This is an explicit product choice; a phone
-- number must not be treated as proof of identity. Independently verify users.
create function public.assign_owner_phone(target_business uuid, target_phone text, target_name text)
returns void language plpgsql security definer set search_path = '' as $$
declare target_user uuid;
begin
 if not public.is_platform_admin() then raise exception 'Not authorized' using errcode='42501'; end if;
 if target_name is null or char_length(trim(target_name)) not between 1 and 120 or target_phone is null or target_phone !~ '^91[6-9][0-9]{9}$' then raise exception 'Invalid input'; end if;
 if not exists (select 1 from public.businesses where id=target_business) then raise exception 'Unable to assign account'; end if;
 select u.id into target_user from auth.users u where u.phone=target_phone;
 if target_user is null then raise exception 'Unable to assign account'; end if;
 insert into public.profiles(id,full_name,role,business_id) values (target_user,trim(target_name),'owner',target_business);
 insert into public.provisioning_audit(actor_id,subject_id,business_id,action) values ((select auth.uid()),target_user,target_business,'owner_assigned');
end $$;
create function public.assign_member_phone(target_member uuid, target_phone text)
returns void language plpgsql security definer set search_path = '' as $$
declare target_user uuid; member_business uuid; member_name text; member_user uuid; member_status text;
begin
 select business_id,full_name,user_id,status into member_business,member_name,member_user,member_status from public.members where id=target_member for update;
 if member_business is null or not public.is_business_owner(member_business) then raise exception 'Not authorized' using errcode='42501'; end if;
 if member_user is not null or member_status <> 'active' or target_phone is null or target_phone !~ '^91[6-9][0-9]{9}$' then raise exception 'Unable to assign account'; end if;
 select u.id into target_user from auth.users u where u.phone=target_phone;
 if target_user is null then raise exception 'Unable to assign account'; end if;
 insert into public.profiles(id,full_name,role,business_id) values (target_user,member_name,'member',member_business);
 update public.members set user_id=target_user where id=target_member;
 insert into public.provisioning_audit(actor_id,subject_id,business_id,action) values ((select auth.uid()),target_user,member_business,'member_assigned');
end $$;
revoke all on function public.assign_owner_phone(uuid,text,text),public.assign_member_phone(uuid,text) from public,anon;
grant execute on function public.assign_owner_phone(uuid,text,text),public.assign_member_phone(uuid,text) to authenticated;
