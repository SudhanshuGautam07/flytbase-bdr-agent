-- One implicit text community per business. No direct membership modification.
create table public.community_messages (
 id uuid primary key default gen_random_uuid(),
 business_id uuid not null references public.businesses(id) on delete restrict,
 author_id uuid not null default auth.uid() references public.profiles(id) on delete restrict,
 body text not null check(char_length(trim(body)) between 1 and 4000),
 created_at timestamptz not null default now(),
 hidden_at timestamptz,
 hidden_by uuid references public.profiles(id) on delete restrict
);
create index community_messages_business_idx on public.community_messages(business_id,created_at desc,id desc);
create function public.can_access_community(target uuid) returns boolean language sql stable security definer set search_path='' as $$
 select exists(select 1 from public.profiles p join public.businesses b on b.id=p.business_id where p.id=(select auth.uid()) and p.business_id=target and b.status='active' and (p.role='owner' or (p.role='member' and exists(select 1 from public.members m where m.user_id=p.id and m.business_id=target and m.status='active'))));
$$;
create function public.community_participants() returns table(id uuid,full_name text,role text) language sql stable security definer set search_path='' as $$
 select p.id,p.full_name,p.role from public.profiles me join public.profiles p on p.business_id=me.business_id
 where me.id=(select auth.uid()) and public.can_access_community(me.business_id) and (p.role='owner' or (p.role='member' and exists(select 1 from public.members m where m.user_id=p.id and m.business_id=me.business_id and m.status='active'))) order by p.full_name,p.id;
$$;
create function public.hide_community_message(target uuid) returns void language plpgsql security definer set search_path='' as $$
declare business uuid;
begin
 select business_id into business from public.community_messages where id=target for update;
 if business is null or not public.is_business_owner(business) then raise exception 'Not authorized' using errcode='42501'; end if;
 update public.community_messages set hidden_at=now(),hidden_by=(select auth.uid()) where id=target and hidden_at is null;
end $$;
revoke all on function public.can_access_community(uuid),public.community_participants(),public.hide_community_message(uuid) from public,anon;
grant execute on function public.can_access_community(uuid),public.community_participants(),public.hide_community_message(uuid) to authenticated;
alter table public.community_messages enable row level security;
revoke all on public.community_messages from public,anon,authenticated;
grant select on public.community_messages to authenticated;
grant insert(business_id,body) on public.community_messages to authenticated;
create policy community_read on public.community_messages for select to authenticated using (public.can_access_community(business_id) and (hidden_at is null or public.is_business_owner(business_id)));
create policy community_insert on public.community_messages for insert to authenticated with check (author_id=(select auth.uid()) and public.can_access_community(business_id));
