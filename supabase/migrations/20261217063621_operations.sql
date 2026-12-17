-- Tenant-safe member attendance and manually confirmed offline payments.
alter table public.members add constraint members_id_business_unique unique (id,business_id);
create table public.attendance_records (
 id uuid primary key default gen_random_uuid(),
 business_id uuid not null references public.businesses(id) on delete restrict,
 member_id uuid not null,
 attendance_date date not null,
 recorded_by uuid not null default auth.uid() references public.profiles(id),
 created_at timestamptz not null default now(),
 foreign key (member_id,business_id) references public.members(id,business_id) on delete restrict,
 unique (business_id, member_id, attendance_date)
);
create table public.member_payments (
 id uuid primary key default gen_random_uuid(),
 business_id uuid not null references public.businesses(id) on delete restrict,
 member_id uuid not null,
 amount_paise integer not null check (amount_paise > 0 and amount_paise <= 100000000),
 paid_on date not null,
 note text check (char_length(note) <= 300),
 recorded_by uuid not null default auth.uid() references public.profiles(id),
 created_at timestamptz not null default now(),
 foreign key (member_id,business_id) references public.members(id,business_id) on delete restrict
);
create index attendance_business_date_idx on public.attendance_records(business_id,attendance_date desc);
create index payments_business_date_idx on public.member_payments(business_id,paid_on desc);
alter table public.attendance_records enable row level security;
alter table public.member_payments enable row level security;
revoke all on public.attendance_records,public.member_payments from anon,authenticated;
grant select on public.attendance_records,public.member_payments to authenticated;
grant insert (business_id,member_id,attendance_date) on public.attendance_records to authenticated;
grant insert (business_id,member_id,amount_paise,paid_on,note) on public.member_payments to authenticated;
create policy attendance_read on public.attendance_records for select to authenticated using (public.is_business_owner(business_id) or (public.belongs_to_business(business_id) and exists (select 1 from public.members m where m.id=member_id and m.business_id=attendance_records.business_id and m.user_id=(select auth.uid()))));
create policy attendance_insert on public.attendance_records for insert to authenticated with check (public.is_business_owner(business_id) and recorded_by=(select auth.uid()));
create policy payments_read on public.member_payments for select to authenticated using (public.is_business_owner(business_id) or (public.belongs_to_business(business_id) and exists (select 1 from public.members m where m.id=member_id and m.business_id=member_payments.business_id and m.user_id=(select auth.uid()))));
create policy payments_insert on public.member_payments for insert to authenticated with check (public.is_business_owner(business_id) and recorded_by=(select auth.uid()));
