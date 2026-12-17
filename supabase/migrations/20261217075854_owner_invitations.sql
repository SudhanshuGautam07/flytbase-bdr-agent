-- An invitation is a bearer secret, not phone verification. Share privately.
create table public.owner_invitations (
 id uuid primary key default gen_random_uuid(),
 business_id uuid not null references public.businesses(id) on delete restrict,
 owner_name text not null check (char_length(trim(owner_name)) between 1 and 120),
 code_hash text not null unique check (code_hash ~ '^[0-9a-f]{64}$'),
 created_by uuid not null references public.profiles(id),
 created_at timestamptz not null default now(),
 expires_at timestamptz not null default (now() + interval '24 hours'),
 consumed_at timestamptz,
 consumed_by uuid references public.profiles(id)
);
alter table public.owner_invitations enable row level security;
revoke all on public.owner_invitations from public,anon,authenticated;

create function public.create_owner_invitation(target_business uuid, target_name text, secret_hash text) returns void
language plpgsql security definer set search_path='' as $$
begin
 if not public.is_platform_admin() then raise exception 'Not authorized' using errcode='42501'; end if;
 if target_name is null or char_length(trim(target_name)) not between 1 and 120 or secret_hash is null or secret_hash !~ '^[0-9a-f]{64}$' then raise exception 'Invalid input' using errcode='22023'; end if;
 if not exists(select 1 from public.businesses b where b.id=target_business and b.status='active') then raise exception 'Business unavailable' using errcode='P1003'; end if;
 insert into public.owner_invitations(business_id,owner_name,code_hash,created_by) values(target_business,trim(target_name),secret_hash,(select auth.uid()));
end $$;

create function public.claim_owner_invitation(secret text) returns void
language plpgsql security definer set search_path='' as $$
declare invite public.owner_invitations%rowtype; current_user_id uuid := (select auth.uid());
begin
 if current_user_id is null then raise exception 'Not authorized' using errcode='42501'; end if;
 if secret is null or secret !~ '^[0-9a-f]{64}$' then raise exception 'Invitation invalid' using errcode='P1010'; end if;
 select * into invite from public.owner_invitations where code_hash=encode(extensions.digest(secret,'sha256'),'hex') for update;
 if invite.id is null or invite.consumed_at is not null or invite.expires_at <= now() or not exists(select 1 from public.businesses b where b.id=invite.business_id and b.status='active') then raise exception 'Invitation invalid' using errcode='P1010'; end if;
 if exists(select 1 from public.profiles p where p.id=current_user_id) then raise exception 'Account already assigned' using errcode='P1002'; end if;
 insert into public.profiles(id,full_name,role,business_id) values(current_user_id,invite.owner_name,'owner',invite.business_id);
 insert into public.provisioning_audit(actor_id,subject_id,business_id,action) values(invite.created_by,current_user_id,invite.business_id,'owner_assigned');
 update public.owner_invitations set consumed_at=now(), consumed_by=current_user_id where id=invite.id;
end $$;
revoke all on function public.create_owner_invitation(uuid,text,text),public.claim_owner_invitation(text) from public,anon;
grant execute on function public.create_owner_invitation(uuid,text,text),public.claim_owner_invitation(text) to authenticated;
