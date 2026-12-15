-- Warehouse role hardening: invoice-only access, with line-level price overrides.
-- This migration is intentionally additive/restrictive and does not modify existing business records.

begin;

-- Staff and payroll data: warehouse users have no access.
drop policy if exists "staff manage attendance" on public.staff_attendance;
create policy "admin accountant manage attendance"
on public.staff_attendance for all to authenticated
using (public.current_role() in ('admin','accountant'))
with check (public.current_role() in ('admin','accountant'));

drop policy if exists "staff manage staff members" on public.staff_members;
create policy "admin accountant manage staff members"
on public.staff_members for all to authenticated
using (public.current_role() in ('admin','accountant'))
with check (public.current_role() in ('admin','accountant'));

drop policy if exists "staff manage payroll entries" on public.staff_payroll_entries;
create policy "admin accountant manage payroll entries"
on public.staff_payroll_entries for all to authenticated
using (public.current_role() in ('admin','accountant'))
with check (public.current_role() in ('admin','accountant'));

-- Profiles: remove the permissive authenticated-wide read policy.
drop policy if exists "Users can view profiles" on public.profiles;

-- Product master is read-only for warehouse users; pricing/master-data changes stay with finance/admin.
drop policy if exists "warehouse manages products" on public.products;
drop policy if exists "staff reads products" on public.products;
create policy "staff reads products"
on public.products for select to authenticated
using (public.current_role() in ('admin','accountant','warehouse'));
create policy "admin accountant manage products"
on public.products for all to authenticated
using (public.current_role() in ('admin','accountant'))
with check (public.current_role() in ('admin','accountant'));

-- Customers/suppliers may be looked up and added from invoice entry, but not edited or deleted by warehouse.
drop policy if exists "staff update customers" on public.customers;
drop policy if exists "staff delete customers" on public.customers;
drop policy if exists "staff update suppliers" on public.suppliers;
drop policy if exists "staff delete suppliers" on public.suppliers;

-- Invoice list visibility is limited to the creator for warehouse operators.
drop policy if exists "staff read invoices" on public.invoices;
create policy "finance reads all invoices"
on public.invoices for select to authenticated
using (public.current_role() in ('admin','accountant'));
create policy "warehouse reads own invoices"
on public.invoices for select to authenticated
using (public.current_role() = 'warehouse' and created_by = auth.uid());

-- Invoice line visibility follows the parent invoice ownership.
drop policy if exists "staff reads invoice items" on public.invoice_items;
create policy "finance reads all invoice items"
on public.invoice_items for select to authenticated
using (public.current_role() in ('admin','accountant'));
create policy "warehouse reads own invoice items"
on public.invoice_items for select to authenticated
using (
  public.current_role() = 'warehouse'
  and exists (
    select 1 from public.invoices i
    where i.id = invoice_items.invoice_id
      and i.created_by = auth.uid()
  )
);

-- Keep the default item price separate from the actual invoice price and record overrides.
alter table public.invoice_items
  add column if not exists default_unit_price numeric,
  add column if not exists price_override_by uuid references auth.users(id),
  add column if not exists price_override_at timestamptz;

comment on column public.invoice_items.default_unit_price is
  'Snapshot of the product default/suggested sale price at invoice entry; distinct from unit_price.';
comment on column public.invoice_items.price_override_by is
  'Authenticated user who overrode the suggested price on this invoice line.';
comment on column public.invoice_items.price_override_at is
  'Timestamp when the invoice-line price was overridden.';

commit;
