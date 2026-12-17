-- Provisioning is based on an already-confirmed Supabase Auth identity.
-- Self-signup never chooses roles, and a profile can never be reassigned via these RPCs.
create table public.provisioning_audit (
 id bigint generated always as identity primary key,
 actor_id uuid not null references public.profiles(id),
 subject_id uuid not null references public.profiles(id),
 business_id uuid not null references public.businesses(id),
 action text not null check (action in ('owner_assigned','member_assigned')),
 created_at timestamptz not null default now()
);
alter table public.provisioning_audit enable row level security;
revoke all on public.provisioning_audit from anon,authenticated;
grant select on public.provisioning_audit to authenticated;
create policy provisioning_audit_admin on public.provisioning_audit for select to authenticated using (public.is_platform_admin());

create function public.assign_owner(target_business uuid, target_email text, target_name text)
returns void language plpgsql security definer set search_path = '' as $$
declare target_user uuid;
begin
 if not public.is_platform_admin() then raise exception 'Not authorized' using errcode = '42501'; end if;
 if target_name is null or char_length(trim(target_name)) not between 1 and 120 or target_email is null or char_length(trim(target_email)) not between 3 and 254 then raise exception 'Invalid input'; end if;
 if not exists (select 1 from public.businesses where id=target_business) then raise exception 'Unable to assign account'; end if;
 select u.id into target_user from auth.users u where lower(u.email)=lower(trim(target_email)) and u.email_confirmed_at is not null;
 if target_user is null then raise exception 'Unable to assign account'; end if;
 insert into public.profiles(id,full_name,role,business_id) values (target_user,trim(target_name),'owner',target_business);
 insert into public.provisioning_audit(actor_id,subject_id,business_id,action) values ((select auth.uid()),target_user,target_business,'owner_assigned');
end $$;

create function public.assign_member(target_member uuid, target_email text)
returns void language plpgsql security definer set search_path = '' as $$
declare target_user uuid; member_business uuid; member_name text; member_user uuid; member_status text;
begin
 select business_id,full_name,user_id,status into member_business,member_name,member_user,member_status from public.members where id=target_member for update;
 if member_business is null or not public.is_business_owner(member_business) then raise exception 'Not authorized' using errcode = '42501'; end if;
 if member_user is not null or member_status <> 'active' or target_email is null or char_length(trim(target_email)) not between 3 and 254 then raise exception 'Unable to assign account'; end if;
 select u.id into target_user from auth.users u where lower(u.email)=lower(trim(target_email)) and u.email_confirmed_at is not null;
 if target_user is null then raise exception 'Unable to assign account'; end if;
 insert into public.profiles(id,full_name,role,business_id) values (target_user,member_name,'member',member_business);
 update public.members set user_id=target_user where id=target_member;
 insert into public.provisioning_audit(actor_id,subject_id,business_id,action) values ((select auth.uid()),target_user,member_business,'member_assigned');
end $$;
revoke all on function public.assign_owner(uuid,text,text) from public,anon;
revoke all on function public.assign_member(uuid,text) from public,anon;
grant execute on function public.assign_owner(uuid,text,text),public.assign_member(uuid,text) to authenticated;
