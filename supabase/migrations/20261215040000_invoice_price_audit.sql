begin;

alter table public.products
  add column if not exists sale_price numeric(14,2);

comment on column public.products.sale_price is
  'Default sale price per product, managed by admin/accountant. Null means no default sale price has been configured.';

-- Price snapshot and override audit fields (also safe if the prior migration is replayed).
alter table public.invoice_items
  add column if not exists default_unit_price numeric(14,2),
  add column if not exists price_override_by uuid references auth.users(id),
  add column if not exists price_override_at timestamptz;

create or replace function public.create_invoice_with_items(
  p_invoice_number text,
  p_invoice_type text,
  p_party_name text,
  p_invoice_date date,
  p_notes text,
  p_items jsonb,
  p_return_direction text default null
) returns uuid
language plpgsql
security definer
set search_path = public
as $function$
declare
  v_id uuid;
  v_total numeric(14,2);
begin
  if not exists (
    select 1 from public.profiles p
    where p.id = auth.uid()
      and p.role::text in ('admin','warehouse','accountant')
      and p.is_active = true
  ) then
    raise exception 'غير مصرح بإنشاء الفواتير';
  end if;

  if p_invoice_type not in ('sale','purchase','return') then
    raise exception 'نوع الفاتورة غير صحيح';
  end if;
  if p_invoice_type = 'return' and (p_return_direction is null or p_return_direction not in ('customer','supplier')) then
    raise exception 'حدد نوع المرتجع';
  end if;
  if p_invoice_type <> 'return' then p_return_direction := null; end if;
  if coalesce(btrim(p_invoice_number),'') = '' or coalesce(btrim(p_party_name),'') = '' then
    raise exception 'رقم الفاتورة واسم العميل أو المورد مطلوبان';
  end if;
  if jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items) = 0 then
    raise exception 'أضف صنفًا واحدًا على الأقل';
  end if;
  if exists (
    select 1 from jsonb_array_elements(p_items) x
    where coalesce(btrim(x->>'item_name'),'') = ''
       or coalesce((x->>'quantity')::numeric,0) <= 0
       or coalesce((x->>'unit_price')::numeric,-1) < 0
  ) then
    raise exception 'بيانات أحد الأصناف غير صحيحة';
  end if;

  select coalesce(sum((x->>'quantity')::numeric * (x->>'unit_price')::numeric),0)
    into v_total
  from jsonb_array_elements(p_items) x;

  insert into public.invoices(
    invoice_number,invoice_type,party_name,invoice_date,notes,status,created_by,total,return_direction
  )
  values(
    btrim(p_invoice_number),p_invoice_type,btrim(p_party_name),coalesce(p_invoice_date,current_date),
    p_notes,'submitted',auth.uid(),v_total,p_return_direction
  )
  returning id into v_id;

  insert into public.invoice_items(
    invoice_id,item_name,item_code,quantity,unit,unit_price,color,
    default_unit_price,price_override_by,price_override_at
  )
  select
    v_id,x->>'item_name',null,(x->>'quantity')::numeric,x->>'unit',(x->>'unit_price')::numeric,
    nullif(btrim(x->>'color'),''),
    nullif(x->>'default_unit_price','')::numeric,
    case
      when nullif(x->>'default_unit_price','') is not null
       and (x->>'unit_price')::numeric is distinct from (x->>'default_unit_price')::numeric
      then auth.uid() else null
    end,
    case
      when nullif(x->>'default_unit_price','') is not null
       and (x->>'unit_price')::numeric is distinct from (x->>'default_unit_price')::numeric
      then now() else null
    end
  from jsonb_array_elements(p_items) x;

  return v_id;
end;
$function$;

create or replace function public.resubmit_returned_invoice(
  p_invoice_id uuid,
  p_invoice_number text,
  p_invoice_type text,
  p_party_name text,
  p_invoice_date date,
  p_notes text,
  p_items jsonb,
  p_return_direction text default null
) returns public.invoices
language plpgsql
security definer
set search_path = public
as $function$
declare
  v_invoice public.invoices;
  v_total numeric(14,2);
begin
  if not exists (
    select 1 from public.profiles p
    where p.id = auth.uid()
      and p.role::text in ('admin','warehouse','accountant')
      and p.is_active = true
  ) then
    raise exception 'غير مصرح بتعديل الفواتير';
  end if;
  if p_invoice_type not in ('sale','purchase','return') then
    raise exception 'نوع الفاتورة غير صحيح';
  end if;
  if p_invoice_type = 'return' and (p_return_direction is null or p_return_direction not in ('customer','supplier')) then
    raise exception 'حدد نوع المرتجع';
  end if;
  if jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items) = 0 then
    raise exception 'أضف صنفًا واحدًا على الأقل';
  end if;
  if exists (
    select 1 from jsonb_array_elements(p_items) x
    where coalesce(btrim(x->>'item_name'),'') = ''
       or coalesce((x->>'quantity')::numeric,0) <= 0
       or coalesce((x->>'unit_price')::numeric,-1) < 0
  ) then
    raise exception 'بيانات أحد الأصناف غير صحيحة';
  end if;

  select coalesce(sum((x->>'quantity')::numeric * (x->>'unit_price')::numeric),0)
    into v_total
  from jsonb_array_elements(p_items) x;

  update public.invoices
  set invoice_number=btrim(p_invoice_number),
      invoice_type=p_invoice_type,
      party_name=btrim(p_party_name),
      invoice_date=coalesce(p_invoice_date,current_date),
      notes=p_notes,
      total=v_total,
      return_direction=case when p_invoice_type='return' then p_return_direction else null end,
      status='submitted',
      reviewer_id=null,
      reviewed_at=null
  where id=p_invoice_id
    and status='returned'
    and (
      created_by=auth.uid()
      or exists(
        select 1 from public.profiles p
        where p.id=auth.uid() and p.role::text='admin' and p.is_active=true
      )
    )
  returning * into v_invoice;

  if v_invoice.id is null then
    raise exception 'الفاتورة ليست مرتجعة أو لا تملك صلاحية تعديلها';
  end if;

  delete from public.invoice_items where invoice_id=p_invoice_id;

  insert into public.invoice_items(
    invoice_id,item_name,item_code,quantity,unit,unit_price,color,
    default_unit_price,price_override_by,price_override_at
  )
  select
    p_invoice_id,x->>'item_name',null,(x->>'quantity')::numeric,x->>'unit',(x->>'unit_price')::numeric,
    nullif(btrim(x->>'color'),''),
    nullif(x->>'default_unit_price','')::numeric,
    case
      when nullif(x->>'default_unit_price','') is not null
       and (x->>'unit_price')::numeric is distinct from (x->>'default_unit_price')::numeric
      then auth.uid() else null
    end,
    case
      when nullif(x->>'default_unit_price','') is not null
       and (x->>'unit_price')::numeric is distinct from (x->>'default_unit_price')::numeric
      then now() else null
    end
  from jsonb_array_elements(p_items) x;

  return v_invoice;
end;
$function$;

-- Ensure warehouse access cannot be inherited from old permissive policies.
drop policy if exists "staff manage attendance" on public.staff_attendance;
drop policy if exists "staff manage staff members" on public.staff_members;
drop policy if exists "staff manage payroll entries" on public.staff_payroll_entries;
drop policy if exists "Users can view profiles" on public.profiles;
drop policy if exists "warehouse manages products" on public.products;
drop policy if exists "staff update customers" on public.customers;
drop policy if exists "staff delete customers" on public.customers;
drop policy if exists "staff update suppliers" on public.suppliers;
drop policy if exists "staff delete suppliers" on public.suppliers;
drop policy if exists "staff read invoices" on public.invoices;
drop policy if exists "staff reads invoice items" on public.invoice_items;

commit;