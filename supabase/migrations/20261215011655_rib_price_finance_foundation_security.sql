-- Applied to production as migration 20261215011655.
-- ABO SALAH: rib base price, finance foundation, and stock-role hardening.
begin;
update public.products set reference_price=345,sale_price=345,reference_price_unit='kg',unit='kg',reference_price_effective_date=current_date,updated_at=now() where item_code='FAB-RIB';
create or replace function public.adjust_stock(p_product_id uuid,p_quantity_change numeric,p_reason text)
returns public.products language plpgsql security definer set search_path=public as $$
declare v public.products;
begin
 if public.current_role() not in ('admin','accountant') then raise exception 'غير مصرح بتسوية المخزون'; end if;
 if p_quantity_change=0 then raise exception 'كمية التسوية لا يمكن أن تكون صفرًا'; end if;
 select * into v from public.products where id=p_product_id for update;
 if v.id is null then raise exception 'الصنف غير موجود'; end if;
 if v.inventory_state<>'verified' then raise exception 'لا يمكن تسوية المخزون قبل اعتماد الجرد الافتتاحي'; end if;
 if v.current_stock+p_quantity_change<0 then raise exception 'التسوية ستجعل الرصيد بالسالب'; end if;
 update public.products set current_stock=current_stock+p_quantity_change,updated_at=now() where id=p_product_id returning * into v;
 insert into public.stock_movements(product_id,quantity_change,reason,created_by) values(p_product_id,p_quantity_change,nullif(btrim(p_reason),''),auth.uid());
 return v;
end; $$;
revoke all on function public.adjust_stock(uuid,numeric,text) from public,anon;
grant execute on function public.adjust_stock(uuid,numeric,text) to authenticated;
revoke all on function public.handle_new_user() from public,anon,authenticated;
revoke all on function public.log_invoice_change() from public,anon,authenticated;
revoke all on function public.log_opening_product_stock() from public,anon,authenticated;
revoke all on function public.post_approved_invoice_to_stock() from public,anon,authenticated;

create table if not exists public.financial_accounts(
 id uuid primary key default gen_random_uuid(),name text not null,
 account_type text not null check(account_type in ('cashbox','bank','wallet')),
 institution text,account_reference text,opening_balance numeric(14,2) not null default 0 check(opening_balance>=0),
 is_active boolean not null default true,created_by uuid references auth.users(id),
 created_at timestamptz not null default now(),updated_at timestamptz not null default now());
create unique index if not exists financial_accounts_single_cashbox on public.financial_accounts(account_type) where account_type='cashbox';

create table if not exists public.financial_transactions(
 id uuid primary key default gen_random_uuid(),account_id uuid not null references public.financial_accounts(id),
 transaction_date date not null default current_date,direction text not null check(direction in ('in','out','transfer_in','transfer_out')),
 category text not null,amount numeric(14,2) not null check(amount>0),
 payment_method text not null check(payment_method in ('cash','bank_transfer','wallet','check','other')),
 reference_no text,counter_account_id uuid references public.financial_accounts(id),
 customer_id uuid references public.customers(id),supplier_id uuid references public.suppliers(id),
 invoice_id uuid references public.invoices(id),notes text,status text not null default 'posted' check(status in ('draft','posted','void')),
 created_by uuid references auth.users(id),created_at timestamptz not null default now(),
 check(not(customer_id is not null and supplier_id is not null)),
 check(direction not in ('transfer_in','transfer_out') or counter_account_id is not null));

create table if not exists public.invoice_payment_allocations(
 id uuid primary key default gen_random_uuid(),transaction_id uuid not null references public.financial_transactions(id),
 invoice_id uuid not null references public.invoices(id),amount numeric(14,2) not null check(amount>0),
 created_by uuid references auth.users(id),created_at timestamptz not null default now(),unique(transaction_id,invoice_id));

create table if not exists public.party_ledger_entries(
 id uuid primary key default gen_random_uuid(),customer_id uuid references public.customers(id),supplier_id uuid references public.suppliers(id),
 entry_date date not null default current_date,entry_type text not null check(entry_type in ('invoice','payment','advance','adjustment','return','check_settlement')),
 debit numeric(14,2) not null default 0 check(debit>=0),credit numeric(14,2) not null default 0 check(credit>=0),
 invoice_id uuid references public.invoices(id),transaction_id uuid references public.financial_transactions(id),description text,
 created_by uuid references auth.users(id),created_at timestamptz not null default now(),
 check((customer_id is not null)::int+(supplier_id is not null)::int=1),
 check((debit>0)::int+(credit>0)::int=1));

create table if not exists public.expense_categories(
 id uuid primary key default gen_random_uuid(),name text not null unique,
 recurrence text not null default 'none' check(recurrence in ('none','monthly','usage_based')),
 is_active boolean not null default true,created_at timestamptz not null default now());
create table if not exists public.expenses(
 id uuid primary key default gen_random_uuid(),expense_date date not null default current_date,
 category_id uuid references public.expense_categories(id),description text not null,
 amount numeric(14,2) not null check(amount>0),financial_transaction_id uuid references public.financial_transactions(id),
 staff_member_id uuid references public.staff_members(id),notes text,created_by uuid references auth.users(id),created_at timestamptz not null default now());

create table if not exists public.check_instruments(
 id uuid primary key default gen_random_uuid(),check_number text not null,bank_name text,drawer_name text,
 amount numeric(14,2) not null check(amount>0),issue_date date,due_date date not null,
 direction text not null check(direction in ('received','issued')),customer_id uuid references public.customers(id),
 supplier_id uuid references public.suppliers(id),status text not null default 'pending'
 check(status in ('pending','collected','paid','returned','cancelled','endorsed')),
 linked_transaction_id uuid references public.financial_transactions(id),notes text,created_by uuid references auth.users(id),
 created_at timestamptz not null default now(),check(not(customer_id is not null and supplier_id is not null)));
create table if not exists public.check_custody_events(
 id uuid primary key default gen_random_uuid(),check_id uuid not null references public.check_instruments(id),
 event_type text not null check(event_type in ('received','endorsed_to_supplier','deposited','collected','paid','returned','cancelled','settlement')),
 event_date date not null default current_date,supplier_id uuid references public.suppliers(id),amount numeric(14,2),
 notes text,created_by uuid references auth.users(id),created_at timestamptz not null default now());

create index if not exists financial_transactions_date_idx on public.financial_transactions(transaction_date);
create index if not exists financial_transactions_party_customer_idx on public.financial_transactions(customer_id);
create index if not exists financial_transactions_party_supplier_idx on public.financial_transactions(supplier_id);
create index if not exists party_ledger_customer_date_idx on public.party_ledger_entries(customer_id,entry_date);
create index if not exists party_ledger_supplier_date_idx on public.party_ledger_entries(supplier_id,entry_date);
create index if not exists checks_due_date_idx on public.check_instruments(due_date,status);

alter table public.financial_accounts enable row level security;
alter table public.financial_transactions enable row level security;
alter table public.invoice_payment_allocations enable row level security;
alter table public.party_ledger_entries enable row level security;
alter table public.expense_categories enable row level security;
alter table public.expenses enable row level security;
alter table public.check_instruments enable row level security;
alter table public.check_custody_events enable row level security;
do $policies$ declare t text; begin
 foreach t in array array['financial_accounts','financial_transactions','invoice_payment_allocations','party_ledger_entries','expense_categories','expenses','check_instruments','check_custody_events'] loop
  execute format('drop policy if exists %I on public.%I',t||'_finance_access',t);
  execute format('create policy %I on public.%I for all to authenticated using (public.current_role() in (''admin'',''accountant'')) with check (public.current_role() in (''admin'',''accountant''))',t||'_finance_access',t);
 end loop;
end $policies$;
insert into public.expense_categories(name,recurrence) values
 ('ايجار المخزن','monthly'),('كهرباء','usage_based'),('نقل','none'),('صيانة','none'),
 ('مياه وانترنت','monthly'),('وجبات','none'),('مصروفات اخرى','none') on conflict(name) do nothing;
insert into public.financial_accounts(name,account_type) values('الخزنة الرئيسية','cashbox') on conflict do nothing;
commit;
