-- Restrict updates to status only; RLS checks the caller's immutable role binding.
grant update (status) on public.businesses to authenticated;
create policy businesses_admin_status on public.businesses for update to authenticated
 using (public.is_platform_admin()) with check (public.is_platform_admin());
grant update (status) on public.members to authenticated;
create policy members_owner_status on public.members for update to authenticated
 using (public.is_business_owner(business_id)) with check (public.is_business_owner(business_id));
