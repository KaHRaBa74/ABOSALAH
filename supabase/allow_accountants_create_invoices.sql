-- Allow accountant users to create invoices and attach their invoice scans.
-- Run once in Supabase Dashboard > SQL Editor.

create or replace function public.create_invoice_with_items(
  p_invoice_number text,
  p_invoice_type text,
  p_party_name text,
  p_invoice_date date,
  p_notes text,
  p_items jsonb,
  p_return_direction text default null
) returns uuid
language plpgsql security definer set search_path=public
as $$
declare
  v_id uuid;
  v_total numeric(14,2);
begin
  if not exists (
    select 1 from public.profiles p
    where p.id=auth.uid() and p.role::text in ('admin','warehouse','accountant') and p.is_active=true
  ) then
    raise exception 'غير مصرح بإنشاء الفواتير';
  end if;

  if p_invoice_type not in ('sale','purchase','return') then
    raise exception 'نوع الفاتورة غير صحيح';
  end if;
  if p_invoice_type='return' and (p_return_direction is null or p_return_direction not in ('customer','supplier')) then
    raise exception 'حدد نوع المرتجع';
  end if;
  if p_invoice_type<>'return' then p_return_direction := null; end if;
  if coalesce(btrim(p_invoice_number),'')='' or coalesce(btrim(p_party_name),'')='' then
    raise exception 'رقم الفاتورة واسم العميل أو المورد مطلوبان';
  end if;
  if jsonb_typeof(p_items)<>'array' or jsonb_array_length(p_items)=0 then
    raise exception 'أضف صنفًا واحدًا على الأقل';
  end if;

  if exists (
    select 1 from jsonb_array_elements(p_items) x
    where coalesce(btrim(x->>'item_name'),'')=''
      or coalesce((x->>'quantity')::numeric,0)<=0
      or coalesce((x->>'unit_price')::numeric,-1)<0
  ) then
    raise exception 'بيانات أحد الأصناف غير صحيحة';
  end if;

  select coalesce(sum((x->>'quantity')::numeric*(x->>'unit_price')::numeric),0)
    into v_total from jsonb_array_elements(p_items) x;

  insert into public.invoices(
    invoice_number,invoice_type,party_name,invoice_date,notes,status,created_by,total,return_direction
  ) values (
    btrim(p_invoice_number),p_invoice_type,btrim(p_party_name),
    coalesce(p_invoice_date,current_date),p_notes,'submitted',auth.uid(),v_total,p_return_direction
  ) returning id into v_id;

  insert into public.invoice_items(invoice_id,item_name,item_code,quantity,unit,unit_price)
  select v_id,x->>'item_name',null,(x->>'quantity')::numeric,x->>'unit',(x->>'unit_price')::numeric
  from jsonb_array_elements(p_items) x;

  return v_id;
end;
$$;

revoke all on function public.create_invoice_with_items(text,text,text,date,text,jsonb,text) from public;
grant execute on function public.create_invoice_with_items(text,text,text,date,text,jsonb,text) to authenticated;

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
language plpgsql security definer set search_path=public
as $$
declare
  v_invoice public.invoices;
  v_total numeric(14,2);
begin
  if not exists (
    select 1 from public.profiles p
    where p.id=auth.uid() and p.role::text in ('admin','warehouse','accountant') and p.is_active=true
  ) then
    raise exception 'غير مصرح بتعديل الفواتير';
  end if;
  if p_invoice_type not in ('sale','purchase','return') then
    raise exception 'نوع الفاتورة غير صحيح';
  end if;
  if p_invoice_type='return' and (p_return_direction is null or p_return_direction not in ('customer','supplier')) then
    raise exception 'حدد نوع المرتجع';
  end if;
  if jsonb_typeof(p_items)<>'array' or jsonb_array_length(p_items)=0 then
    raise exception 'أضف صنفًا واحدًا على الأقل';
  end if;
  if exists (
    select 1 from jsonb_array_elements(p_items) x
    where coalesce(btrim(x->>'item_name'),'')=''
      or coalesce((x->>'quantity')::numeric,0)<=0
      or coalesce((x->>'unit_price')::numeric,-1)<0
  ) then
    raise exception 'بيانات أحد الأصناف غير صحيحة';
  end if;

  select coalesce(sum((x->>'quantity')::numeric*(x->>'unit_price')::numeric),0)
    into v_total from jsonb_array_elements(p_items) x;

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
    and (created_by=auth.uid() or exists(
      select 1 from public.profiles p where p.id=auth.uid() and p.role::text='admin' and p.is_active=true
    ))
  returning * into v_invoice;

  if v_invoice.id is null then
    raise exception 'الفاتورة ليست مرتجعة أو لا تملك صلاحية تعديلها';
  end if;

  delete from public.invoice_items where invoice_id=p_invoice_id;
  insert into public.invoice_items(invoice_id,item_name,item_code,quantity,unit,unit_price)
  select p_invoice_id,x->>'item_name',null,(x->>'quantity')::numeric,x->>'unit',(x->>'unit_price')::numeric
  from jsonb_array_elements(p_items) x;

  return v_invoice;
end;
$$;

revoke all on function public.resubmit_returned_invoice(uuid,text,text,text,date,text,jsonb,text) from public;
grant execute on function public.resubmit_returned_invoice(uuid,text,text,text,date,text,jsonb,text) to authenticated;


drop policy if exists "warehouse adds attachments" on public.invoice_attachments;
create policy "warehouse adds attachments" on public.invoice_attachments
for insert to authenticated
with check (
  uploaded_by=auth.uid()
  and exists (
    select 1 from public.invoices i
    where i.id=invoice_id
      and (i.created_by=auth.uid() or public.current_role()='admin')
      and i.status in ('submitted','returned')
  )
  and public.current_role() in ('warehouse','admin','accountant')
);

drop policy if exists "invoice scans upload by creator" on storage.objects;
create policy "invoice scans upload by creator" on storage.objects
for insert to authenticated
with check (
  bucket_id='invoice-scans'
  and public.current_role() in ('warehouse','admin','accountant')
  and exists (
    select 1 from public.invoices i
    where i.id::text=(storage.foldername(name))[1]
      and (i.created_by=auth.uid() or public.current_role()='admin')
      and i.status in ('submitted','returned')
  )
);

notify pgrst, 'reload schema';
