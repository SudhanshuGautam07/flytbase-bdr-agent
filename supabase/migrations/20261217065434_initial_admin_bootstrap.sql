-- A bootstrap code is never included in the migration. A trusted operator must
-- install a SHA-256 hash of a cryptographically random 32-byte hex code and a
-- short expiry after the app and phone signup are operational. Phone ownership is not verified when SMS auto-confirm is enabled.
create table public.admin_bootstrap (
 singleton boolean primary key default true check (singleton),
 code_hash bytea not null check (octet_length(code_hash)=32),
 expires_at timestamptz not null,
 consumed_at timestamptz,
 consumed_by uuid references auth.users(id)
);
alter table public.admin_bootstrap enable row level security;
revoke all on public.admin_bootstrap from public, anon, authenticated;

create function public.claim_initial_admin(setup_code text, display_name text)
returns void language plpgsql security definer set search_path = '' as $$
declare claim public.admin_bootstrap%rowtype;
begin
 if (select auth.uid()) is null or setup_code is null or setup_code !~ '^[0-9a-f]{64}$'
    or display_name is null or char_length(trim(display_name)) not between 1 and 120 then
   raise exception 'Unable to complete setup' using errcode='42501';
 end if;
 -- Lock the singleton through the entire profile insert and code consumption.
 select * into claim from public.admin_bootstrap where singleton=true for update;
 if not found or claim.consumed_at is not null or claim.expires_at <= now()
    or claim.code_hash <> extensions.digest(setup_code, 'sha256')
    or exists (select 1 from public.profiles where role='super_admin')
    or not exists (select 1 from auth.users where id=(select auth.uid()) and phone_confirmed_at is not null and phone is not null)
    or exists (select 1 from public.profiles where id=(select auth.uid())) then
   raise exception 'Unable to complete setup' using errcode='42501';
 end if;
 insert into public.profiles(id,full_name,role,business_id)
 values ((select auth.uid()),trim(display_name),'super_admin',null);
 update public.admin_bootstrap set consumed_at=now(),consumed_by=(select auth.uid()) where singleton=true;
end $$;
revoke all on function public.claim_initial_admin(text,text) from public,anon;
grant execute on function public.claim_initial_admin(text,text) to authenticated;
