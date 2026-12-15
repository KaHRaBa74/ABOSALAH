-- ABO SALAH ERP finance foundation (REVIEW PROPOSAL ONLY)
-- Additive schema proposal. Do NOT apply to production until reviewed against the live schema,
-- role model, account mapping, and test data. Existing business tables and rows are untouched.

begin;

create table if not exists public.financial_accounts (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  name text not null,
  account_type text not null check (account_type in
    ('asset','liability','equity','revenue','expense')),
  parent_id uuid references public.financial_accounts(id),
  is_control boolean not null default false,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (parent_id is null or parent_id <> id)
);

create table if not exists public.cashboxes (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  opening_balance numeric(14,2) not null default 0,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.bank_accounts (
  id uuid primary key default gen_random_uuid(),
  bank_name text not null,
  account_name text,
  account_last4 text,
  currency text not null default 'EGP',
  opening_balance numeric(14,2) not null default 0,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  check (account_last4 is null or account_last4 ~ '^[0-9]{4}$')
);

create table if not exists public.e_wallets (
  id uuid primary key default gen_random_uuid(),
  provider text not null,
  wallet_name text not null,
  phone_last4 text,
  opening_balance numeric(14,2) not null default 0,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.journal_entries (
  id uuid primary key default gen_random_uuid(),
  entry_number text not null unique,
  entry_date date not null default current_date,
  description text not null,
  source_type text,
  source_id uuid,
  status text not null default 'draft' check (status in ('draft','posted','reversed')),
  posted_at timestamptz,
  created_by uuid references public.profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists journal_entries_date_idx
  on public.journal_entries(entry_date desc);

create table if not exists public.journal_lines (
  id uuid primary key default gen_random_uuid(),
  journal_entry_id uuid not null references public.journal_entries(id) on delete cascade,
  account_id uuid not null references public.financial_accounts(id),
  description text,
  debit numeric(14,2) not null default 0 check (debit >= 0),
  credit numeric(14,2) not null default 0 check (credit >= 0),
  customer_id uuid references public.customers(id),
  supplier_id uuid references public.suppliers(id),
  staff_id uuid references public.staff_members(id),
  created_at timestamptz not null default now(),
  check ((debit > 0 and credit = 0) or (credit > 0 and debit = 0))
);
create index if not exists journal_lines_entry_idx on public.journal_lines(journal_entry_id);
create index if not exists journal_lines_account_idx on public.journal_lines(account_id);

create table if not exists public.payment_transactions (
  id uuid primary key default gen_random_uuid(),
  transaction_number text not null unique,
  transaction_date date not null default current_date,
  direction text not null check (direction in ('receipt','payment','transfer')),
  method text not null check (method in ('cash','bank','wallet','cheque')),
  amount numeric(14,2) not null check (amount > 0),
  status text not null default 'completed'
    check (status in ('pending','completed','cleared','bounced','cancelled')),
  cashbox_id uuid references public.cashboxes(id),
  bank_account_id uuid references public.bank_accounts(id),
  wallet_id uuid references public.e_wallets(id),
  customer_id uuid references public.customers(id),
  supplier_id uuid references public.suppliers(id),
  staff_id uuid references public.staff_members(id),
  invoice_id uuid references public.invoices(id),
  transfer_reference text,
  notes text,
  journal_entry_id uuid references public.journal_entries(id),
  created_by uuid references public.profiles(id),
  created_at timestamptz not null default now(),
  check (
    (method = 'cash' and cashbox_id is not null and bank_account_id is null and wallet_id is null)
    or (method = 'bank' and bank_account_id is not null and cashbox_id is null and wallet_id is null)
    or (method = 'wallet' and wallet_id is not null and cashbox_id is null and bank_account_id is null)
    or (method = 'cheque')
  )
);
create index if not exists payment_transactions_date_idx
  on public.payment_transactions(transaction_date desc);
create index if not exists payment_transactions_invoice_idx
  on public.payment_transactions(invoice_id);

create table if not exists public.cheques (
  id uuid primary key default gen_random_uuid(),
  cheque_number text not null,
  cheque_type text not null check (cheque_type in ('received','issued')),
  cheque_date date,
  due_date date not null,
  amount numeric(14,2) not null check (amount > 0),
  bank_name text,
  drawer_or_payee text,
  customer_id uuid references public.customers(id),
  supplier_id uuid references public.suppliers(id),
  payment_transaction_id uuid references public.payment_transactions(id),
  status text not null default 'pending'
    check (status in ('pending','deposited','cleared','bounced','cancelled')),
  notes text,
  created_by uuid references public.profiles(id),
  created_at timestamptz not null default now()
);
create index if not exists cheques_due_idx on public.cheques(due_date,status);

create table if not exists public.expense_categories (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  account_id uuid references public.financial_accounts(id),
  is_active boolean not null default true
);

create table if not exists public.expenses (
  id uuid primary key default gen_random_uuid(),
  expense_number text not null unique,
  expense_date date not null default current_date,
  category_id uuid references public.expense_categories(id),
  description text not null,
  amount numeric(14,2) not null check (amount > 0),
  payment_transaction_id uuid references public.payment_transactions(id),
  staff_id uuid references public.staff_members(id),
  expense_scope text not null default 'operating'
    check (expense_scope in ('operating','external','staff','management','meals','other')),
  journal_entry_id uuid references public.journal_entries(id),
  notes text,
  created_by uuid references public.profiles(id),
  created_at timestamptz not null default now()
);
create index if not exists expenses_date_idx on public.expenses(expense_date desc);

create table if not exists public.staff_meals (
  id uuid primary key default gen_random_uuid(),
  meal_date date not null default current_date,
  meal_type text not null default 'daily',
  quantity numeric(10,2) not null default 1 check (quantity > 0),
  unit_cost numeric(14,2) not null check (unit_cost >= 0),
  total_cost numeric(14,2) generated always as (round(quantity * unit_cost,2)) stored,
  staff_id uuid references public.staff_members(id),
  notes text,
  expense_id uuid references public.expenses(id),
  created_by uuid references public.profiles(id),
  created_at timestamptz not null default now()
);
create index if not exists staff_meals_date_idx on public.staff_meals(meal_date desc);

-- RLS: financial records are available only to authenticated admin/accountant profiles.
-- Warehouse staff keep their existing operational access and do not receive ledger access.
do $$
declare t text;
begin
  foreach t in array array[
    'financial_accounts','cashboxes','bank_accounts','e_wallets',
    'journal_entries','journal_lines','payment_transactions','cheques',
    'expense_categories','expenses','staff_meals'
  ] loop
    execute format('alter table public.%I enable row level security',t);
    execute format('drop policy if exists %I on public.%I',t||'_finance_access',t);
    execute format(
      'create policy %I on public.%I for all to authenticated using (public.current_role() = any (array[''admin'',''accountant''])) with check (public.current_role() = any (array[''admin'',''accountant'']))',
      t||'_finance_access',t
    );
    execute format('grant select,insert,update,delete on public.%I to authenticated',t);
  end loop;
end $$;

-- Posting is intentionally explicit: a journal cannot be posted unless it balances.
create or replace function public.post_balanced_journal_entry(p_entry_id uuid)
returns void
language plpgsql
security invoker
set search_path = public
as $$
declare
  v_status text;
  v_debit numeric(14,2);
  v_credit numeric(14,2);
  v_count integer;
begin
  if public.current_role() not in ('admin','accountant') then
    raise exception 'not authorized';
  end if;

  select status into v_status
  from public.journal_entries
  where id = p_entry_id
  for update;

  if not found then raise exception 'journal entry not found'; end if;
  if v_status <> 'draft' then raise exception 'only draft entries can be posted'; end if;

  select count(*), coalesce(sum(debit),0), coalesce(sum(credit),0)
    into v_count,v_debit,v_credit
  from public.journal_lines
  where journal_entry_id = p_entry_id;

  if v_count < 2 or v_debit <= 0 or v_debit <> v_credit then
    raise exception 'journal entry is not balanced';
  end if;

  update public.journal_entries
  set status='posted', posted_at=now(), updated_at=now()
  where id=p_entry_id;
end;
$$;
revoke all on function public.post_balanced_journal_entry(uuid) from public, anon;
grant execute on function public.post_balanced_journal_entry(uuid) to authenticated;

commit;
