create table if not exists public.invoice_item_rolls (
 id uuid primary key default gen_random_uuid(),
 invoice_item_id uuid not null references public.invoice_items(id) on delete cascade,
 roll_number text not null,
 length_meters numeric(12,3) not null check(length_meters>0),
 sort_order integer not null default 0,
 created_at timestamptz not null default now(),
 unique(invoice_item_id,roll_number)
);
create index if not exists invoice_item_rolls_item_idx on public.invoice_item_rolls(invoice_item_id,sort_order);
alter table public.invoice_item_rolls enable row level security;
drop policy if exists "staff read invoice rolls" on public.invoice_item_rolls;
create policy "staff read invoice rolls" on public.invoice_item_rolls for select to authenticated using (exists(select 1 from public.invoice_items ii join public.invoices i on i.id=ii.invoice_id where ii.id=invoice_item_id) and public."current_role"() = any(array['admin','warehouse','accountant']));
drop policy if exists "staff insert invoice rolls" on public.invoice_item_rolls;
create policy "staff insert invoice rolls" on public.invoice_item_rolls for insert to authenticated with check (exists(select 1 from public.invoice_items ii join public.invoices i on i.id=ii.invoice_id where ii.id=invoice_item_id and (i.status='submitted' or public."current_role"()='admin')) and public."current_role"() = any(array['admin','warehouse','accountant']));
drop policy if exists "staff update invoice rolls" on public.invoice_item_rolls;
create policy "staff update invoice rolls" on public.invoice_item_rolls for update to authenticated using (public."current_role"() = any(array['admin','warehouse','accountant'])) with check (public."current_role"() = any(array['admin','warehouse','accountant']));
drop policy if exists "staff delete invoice rolls" on public.invoice_item_rolls;
create policy "staff delete invoice rolls" on public.invoice_item_rolls for delete to authenticated using (public."current_role"() = any(array['admin','warehouse','accountant']));
grant select,insert,update,delete on public.invoice_item_rolls to authenticated;
create table if not exists public.staff_members (
 id uuid primary key default gen_random_uuid(), name text not null unique,
 daily_wage numeric(12,2) not null default 0 check(daily_wage>=0),
 is_active boolean not null default true, created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table if not exists public.staff_attendance (
 id uuid primary key default gen_random_uuid(), staff_id uuid not null references public.staff_members(id) on delete cascade,
 attendance_date date not null, status text not null check(status in ('present','absent')), notes text,
 created_by uuid references public.profiles(id), created_at timestamptz not null default now(), unique(staff_id,attendance_date)
);
create index if not exists staff_attendance_date_idx on public.staff_attendance(attendance_date,staff_id);
create table if not exists public.staff_payroll_entries (
 id uuid primary key default gen_random_uuid(), staff_id uuid not null references public.staff_members(id) on delete cascade,
 entry_date date not null default current_date, entry_type text not null check(entry_type in ('bonus','deduction','advance')),
 amount numeric(12,2) not null check(amount>0), notes text, created_by uuid references public.profiles(id), created_at timestamptz not null default now()
);
create index if not exists staff_payroll_staff_date_idx on public.staff_payroll_entries(staff_id,entry_date);
alter table public.staff_members enable row level security;
alter table public.staff_attendance enable row level security;
alter table public.staff_payroll_entries enable row level security;
drop policy if exists "staff manage staff members" on public.staff_members;
create policy "staff manage staff members" on public.staff_members for all to authenticated using(public."current_role"()=any(array['admin','warehouse','accountant'])) with check(public."current_role"()=any(array['admin','warehouse','accountant']));
drop policy if exists "staff manage attendance" on public.staff_attendance;
create policy "staff manage attendance" on public.staff_attendance for all to authenticated using(public."current_role"()=any(array['admin','warehouse','accountant'])) with check(public."current_role"()=any(array['admin','warehouse','accountant']));
drop policy if exists "staff manage payroll entries" on public.staff_payroll_entries;
create policy "staff manage payroll entries" on public.staff_payroll_entries for all to authenticated using(public."current_role"()=any(array['admin','warehouse','accountant'])) with check(public."current_role"()=any(array['admin','warehouse','accountant']));
grant select,insert,update,delete on public.staff_members,public.staff_attendance,public.staff_payroll_entries to authenticated;
insert into public.staff_members(name) values ('شعبان'),('بسام'),('صلاح'),('إسلام'),('حسين'),('سمارة') on conflict(name) do nothing;
