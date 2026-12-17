-- Member status is an authorization boundary, not just a dashboard label.
-- Owner access continues as before. An inactive/unlinked member loses access
-- through belongs_to_business policies while the authentication account remains.
create or replace function public.belongs_to_business(target uuid) returns boolean language sql stable security definer set search_path = '' as $$
 select exists (
  select 1 from public.profiles p join public.businesses b on b.id=p.business_id
  where p.id=(select auth.uid()) and p.business_id=target and b.status='active'
   and (p.role='owner' or (p.role='member' and exists (
    select 1 from public.members m where m.user_id=p.id and m.business_id=target and m.status='active'
   )))
 );
$$;
