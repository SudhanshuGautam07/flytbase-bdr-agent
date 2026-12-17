-- Foundation only. Apply to a dedicated development project after review.
-- Profiles are provisioned by a trusted administrator, never by client signup metadata.
create table public.businesses (
 id uuid primary key default gen_random_uuid(),
 name text not null check (char_length(trim(name)) between 2 and 120),
 category text not null check (category in ('library','gym','coaching')),
 status text not null default 'active' check (status in ('active','inactive','suspended')),
 created_at timestamptz not null default now()
);
create table public.profiles (
 id uuid primary key references auth.users(id) on delete cascade,
 full_name text not null check (char_length(trim(full_name)) between 1 and 120),
 role text not null check (role in ('super_admin','owner','member')),
 business_id uuid references public.businesses(id) on delete restrict,
 created_at timestamptz not null default now(),
 check ((role = 'super_admin' and business_id is null) or (role in ('owner','member') and business_id is not null))
);
create table public.members (
 id uuid primary key default gen_random_uuid(),
 business_id uuid not null references public.businesses(id) on delete restrict,
 user_id uuid references public.profiles(id) on delete set null,
 full_name text not null check (char_length(trim(full_name)) between 2 and 120),
 phone text check (char_length(phone) <= 30),
 status text not null default 'active' check (status in ('active','inactive')),
 created_at timestamptz not null default now()
);
create index members_business_created_idx on public.members (business_id, created_at desc);
create unique index members_user_business_idx on public.members (business_id, user_id) where user_id is not null;

-- Definer functions only read the caller's immutable role binding. They bypass RLS
-- to avoid recursive policy evaluation; callers cannot alter profiles themselves.
create function public.is_platform_admin() returns boolean language sql stable security definer set search_path = '' as $$
 select exists (select 1 from public.profiles where id = (select auth.uid()) and role = 'super_admin');
$$;
create function public.is_business_owner(target uuid) returns boolean language sql stable security definer set search_path = '' as $$
 select exists (select 1 from public.profiles p join public.businesses b on b.id=p.business_id where p.id=(select auth.uid()) and p.role='owner' and p.business_id=target and b.status='active');
$$;
create function public.belongs_to_business(target uuid) returns boolean language sql stable security definer set search_path = '' as $$
 select exists (select 1 from public.profiles p join public.businesses b on b.id=p.business_id where p.id=(select auth.uid()) and p.business_id=target and b.status='active');
$$;
revoke all on function public.is_platform_admin() from public;
revoke all on function public.is_business_owner(uuid) from public;
revoke all on function public.belongs_to_business(uuid) from public;
grant execute on function public.is_platform_admin(), public.is_business_owner(uuid), public.belongs_to_business(uuid) to authenticated;

alter table public.profiles enable row level security;
alter table public.businesses enable row level security;
alter table public.members enable row level security;
revoke all on public.profiles, public.businesses, public.members from anon, authenticated;
grant select on public.profiles to authenticated;
grant select, insert on public.businesses to authenticated;
grant select, insert on public.members to authenticated;
create policy profiles_read_self on public.profiles for select to authenticated using (id=(select auth.uid()));
create policy businesses_read on public.businesses for select to authenticated using (public.is_platform_admin() or public.belongs_to_business(id));
create policy businesses_admin_insert on public.businesses for insert to authenticated with check (public.is_platform_admin());
create policy members_read on public.members for select to authenticated using (public.is_platform_admin() or public.is_business_owner(business_id) or (user_id=(select auth.uid()) and public.belongs_to_business(business_id)));
create policy members_owner_insert on public.members for insert to authenticated with check (public.is_business_owner(business_id) and user_id is null and status='active');
