-- Text-only private messages. An admin-owner conversation belongs to exactly
-- one admin and one owner; an owner-member conversation belongs to exactly
-- one owner and one linked active member in the same active business.
create table public.private_conversations (
 id uuid primary key default gen_random_uuid(),
 kind text not null check (kind in ('admin_owner','owner_member')),
 business_id uuid not null references public.businesses(id) on delete restrict,
 owner_id uuid not null references public.profiles(id) on delete restrict,
 counterpart_id uuid not null references public.profiles(id) on delete restrict,
 created_at timestamptz not null default now(),
 unique (kind,owner_id,counterpart_id),
 check (owner_id <> counterpart_id)
);
create table public.private_messages (
 id uuid primary key default gen_random_uuid(),
 conversation_id uuid not null references public.private_conversations(id) on delete restrict,
 author_id uuid not null default auth.uid() references public.profiles(id) on delete restrict,
 body text not null check (char_length(trim(body)) between 1 and 4000),
 created_at timestamptz not null default now()
);
create index private_conversations_owner_idx on public.private_conversations(owner_id,created_at desc);
create index private_conversations_counterpart_idx on public.private_conversations(counterpart_id,created_at desc);
create index private_messages_conversation_idx on public.private_messages(conversation_id,created_at desc,id desc);

create function public.can_access_private_conversation(target uuid) returns boolean
language sql stable security definer set search_path='' as $$
 select exists (
  select 1 from public.private_conversations c
  join public.profiles o on o.id=c.owner_id and o.role='owner' and o.business_id=c.business_id
  join public.profiles p on p.id=c.counterpart_id
  join public.businesses b on b.id=c.business_id
  where c.id=target and (select auth.uid()) in (c.owner_id,c.counterpart_id)
   and ((c.kind='admin_owner' and p.role='super_admin') or
        (c.kind='owner_member' and p.role='member' and p.business_id=c.business_id and b.status='active'
         and exists (select 1 from public.members m where m.user_id=p.id and m.business_id=c.business_id and m.status='active')))
 );
$$;

-- Only minimal contact data is returned; no phone numbers or other profile data.
create function public.private_message_contacts() returns table (id uuid, full_name text, relation text, business_name text)
language sql stable security definer set search_path='' as $$
 select other.id,other.full_name,other.role,b.name
 from public.profiles me
 join public.profiles other on other.id<>me.id
 left join public.businesses b on b.id=case when me.role='super_admin' then other.business_id else me.business_id end
 where me.id=(select auth.uid()) and (
  (me.role='super_admin' and other.role='owner') or
  (me.role='owner' and other.role='super_admin') or
  (me.role='owner' and other.role='member' and other.business_id=me.business_id and b.status='active'
   and exists(select 1 from public.members m where m.user_id=other.id and m.business_id=me.business_id and m.status='active')) or
  (me.role='member' and other.role='owner' and other.business_id=me.business_id and b.status='active'
   and exists(select 1 from public.members m where m.user_id=me.id and m.business_id=me.business_id and m.status='active'))
 ) order by other.full_name,other.id;
$$;
create function public.start_private_conversation(target uuid) returns uuid
language plpgsql security definer set search_path='' as $$
declare me public.profiles%rowtype; other public.profiles%rowtype; owner_uuid uuid; counterpart_uuid uuid; business_uuid uuid; conversation_kind text; result uuid;
begin
 select * into me from public.profiles where id=(select auth.uid());
 select * into other from public.profiles where id=target;
 if me.id is null or other.id is null or me.id=other.id then raise exception 'Not authorized' using errcode='42501'; end if;
 if me.role='super_admin' and other.role='owner' then owner_uuid=other.id; counterpart_uuid=me.id; business_uuid=other.business_id; conversation_kind='admin_owner';
 elsif me.role='owner' and other.role='super_admin' then owner_uuid=me.id; counterpart_uuid=other.id; business_uuid=me.business_id; conversation_kind='admin_owner';
 elsif me.role='owner' and other.role='member' then owner_uuid=me.id; counterpart_uuid=other.id; business_uuid=me.business_id; conversation_kind='owner_member';
 elsif me.role='member' and other.role='owner' then owner_uuid=other.id; counterpart_uuid=me.id; business_uuid=other.business_id; conversation_kind='owner_member';
 else raise exception 'Not authorized' using errcode='42501'; end if;
 if conversation_kind='owner_member' and (me.business_id is distinct from other.business_id
    or not exists (select 1 from public.businesses where id=business_uuid and status='active')
    or not exists (select 1 from public.members where user_id=counterpart_uuid and business_id=business_uuid and status='active')) then
  raise exception 'Not authorized' using errcode='42501';
 end if;
 insert into public.private_conversations(kind,business_id,owner_id,counterpart_id)
 values(conversation_kind,business_uuid,owner_uuid,counterpart_uuid)
 on conflict(kind,owner_id,counterpart_id) do update set owner_id=excluded.owner_id returning id into result;
 return result;
end $$;
revoke all on function public.can_access_private_conversation(uuid),public.private_message_contacts(),public.start_private_conversation(uuid) from public,anon;
grant execute on function public.can_access_private_conversation(uuid),public.private_message_contacts(),public.start_private_conversation(uuid) to authenticated;
alter table public.private_conversations enable row level security;
alter table public.private_messages enable row level security;
revoke all on public.private_conversations,public.private_messages from public,anon,authenticated;
grant select on public.private_conversations,public.private_messages to authenticated;
grant insert (conversation_id,body) on public.private_messages to authenticated;
create policy conversations_participant_read on public.private_conversations for select to authenticated using (public.can_access_private_conversation(id));
create policy private_message_read on public.private_messages for select to authenticated using (public.can_access_private_conversation(conversation_id));
create policy private_message_insert on public.private_messages for insert to authenticated with check (author_id=(select auth.uid()) and public.can_access_private_conversation(conversation_id));
