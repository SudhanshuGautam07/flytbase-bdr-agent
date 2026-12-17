-- Support tickets: a member and the owner of that same active business only.
create table public.support_tickets (
 id uuid primary key default gen_random_uuid(),
 business_id uuid not null references public.businesses(id) on delete restrict,
 created_by uuid not null default auth.uid() references public.profiles(id) on delete restrict,
 subject text not null check (char_length(trim(subject)) between 3 and 120),
 description text not null check (char_length(trim(description)) between 3 and 4000),
 status text not null default 'open' check (status in ('open','in_progress','resolved')),
 created_at timestamptz not null default now()
);
create index support_tickets_business_created_idx on public.support_tickets (business_id,created_at desc);
create table public.support_replies (
 id uuid primary key default gen_random_uuid(),
 ticket_id uuid not null references public.support_tickets(id) on delete cascade,
 author_id uuid not null default auth.uid() references public.profiles(id) on delete restrict,
 body text not null check (char_length(trim(body)) between 1 and 4000),
 created_at timestamptz not null default now()
);
create index support_replies_ticket_created_idx on public.support_replies (ticket_id,created_at);

-- Definer is used only for the visibility check and has a fixed empty search path.
create function public.can_access_ticket(target uuid) returns boolean language sql stable security definer set search_path = '' as $$
 select exists (
   select 1 from public.support_tickets t
   where t.id = target and (public.is_business_owner(t.business_id) or
     (t.created_by = (select auth.uid()) and public.belongs_to_business(t.business_id)))
 );
$$;
revoke all on function public.can_access_ticket(uuid) from public;
grant execute on function public.can_access_ticket(uuid) to authenticated;
alter table public.support_tickets enable row level security;
alter table public.support_replies enable row level security;
revoke all on public.support_tickets, public.support_replies from anon, authenticated;
grant select on public.support_tickets, public.support_replies to authenticated;
-- Column grants prevent clients forging author, timestamps, IDs or initial status.
grant insert (business_id,subject,description) on public.support_tickets to authenticated;
grant update (status) on public.support_tickets to authenticated;
grant insert (ticket_id,body) on public.support_replies to authenticated;
create policy ticket_read on public.support_tickets for select to authenticated
 using (public.is_business_owner(business_id) or (created_by=(select auth.uid()) and public.belongs_to_business(business_id)));
create policy ticket_member_create on public.support_tickets for insert to authenticated
 with check (created_by=(select auth.uid()) and public.belongs_to_business(business_id) and exists (select 1 from public.profiles p where p.id=(select auth.uid()) and p.role='member' and p.business_id=support_tickets.business_id));
create policy ticket_owner_status on public.support_tickets for update to authenticated
 using (public.is_business_owner(business_id)) with check (public.is_business_owner(business_id));
create policy reply_read on public.support_replies for select to authenticated using (public.can_access_ticket(ticket_id));
create policy reply_create on public.support_replies for insert to authenticated with check (author_id=(select auth.uid()) and public.can_access_ticket(ticket_id));
