-- Customer and supplier records, invoice linkage, archival, and admin item maintenance.
create table if not exists public.customers (
 id uuid primary key default gen_random_uuid(), name text not null, phone text, notes text,
 is_active boolean not null default true, created_by uuid references public.profiles(id),
 created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table if not exists public.suppliers (
 id uuid primary key default gen_random_uuid(), name text not null, phone text, notes text,
 is_active boolean not null default true, created_by uuid references public.profiles(id),
 created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
alter table public.invoices add column if not exists customer_id uuid references public.customers(id);
alter table public.invoices add column if not exists supplier_id uuid references public.suppliers(id);
alter table public.invoices add column if not exists deleted_at timestamptz;
create index if not exists customers_name_idx on public.customers(name);
create index if not exists suppliers_name_idx on public.suppliers(name);
create index if not exists invoices_customer_id_idx on public.invoices(customer_id);
create index if not exists invoices_supplier_id_idx on public.invoices(supplier_id);
create index if not exists invoices_not_deleted_idx on public.invoices(created_at desc) where deleted_at is null;
alter table public.customers enable row level security;
alter table public.suppliers enable row level security;
drop policy if exists "staff read customers" on public.customers;
create policy "staff read customers" on public.customers for select to authenticated using (public."current_role"() = any(array['admin','warehouse','accountant']));
drop policy if exists "staff insert customers" on public.customers;
create policy "staff insert customers" on public.customers for insert to authenticated with check (public."current_role"() = any(array['admin','warehouse','accountant']));
drop policy if exists "staff update customers" on public.customers;
create policy "staff update customers" on public.customers for update to authenticated using (public."current_role"() = any(array['admin','warehouse','accountant'])) with check (public."current_role"() = any(array['admin','warehouse','accountant']));
drop policy if exists "staff delete customers" on public.customers;
create policy "staff delete customers" on public.customers for delete to authenticated using (public."current_role"() = any(array['admin','warehouse','accountant']));
drop policy if exists "staff read suppliers" on public.suppliers;
create policy "staff read suppliers" on public.suppliers for select to authenticated using (public."current_role"() = any(array['admin','warehouse','accountant']));
drop policy if exists "staff insert suppliers" on public.suppliers;
create policy "staff insert suppliers" on public.suppliers for insert to authenticated with check (public."current_role"() = any(array['admin','warehouse','accountant']));
drop policy if exists "staff update suppliers" on public.suppliers;
create policy "staff update suppliers" on public.suppliers for update to authenticated using (public."current_role"() = any(array['admin','warehouse','accountant'])) with check (public."current_role"() = any(array['admin','warehouse','accountant']));
drop policy if exists "staff delete suppliers" on public.suppliers;
create policy "staff delete suppliers" on public.suppliers for delete to authenticated using (public."current_role"() = any(array['admin','warehouse','accountant']));
drop policy if exists "admin soft deletes invoices" on public.invoices;
create policy "admin soft deletes invoices" on public.invoices for update to authenticated using (public."current_role"() = 'admin') with check (public."current_role"() = 'admin');
drop policy if exists "admin manages invoice items" on public.invoice_items;
create policy "admin manages invoice items" on public.invoice_items for all to authenticated using (public."current_role"() = 'admin') with check (public."current_role"() = 'admin');
grant select, insert, update, delete on public.customers, public.suppliers to authenticated;
grant select, update on public.invoices to authenticated;
create or replace function public.link_invoice_party()
returns trigger language plpgsql set search_path=public as $$
declare cid uuid; sid uuid; cnt integer;
begin
 new.customer_id := null; new.supplier_id := null;
 if new.invoice_type='sale' or (new.invoice_type='return' and new.return_direction='customer') then
   select count(*) into cnt from public.customers where name=new.party_name and is_active=true;
   if cnt=1 then select id into cid from public.customers where name=new.party_name and is_active=true; new.customer_id:=cid; end if;
 elsif new.invoice_type='purchase' or (new.invoice_type='return' and new.return_direction='supplier') then
   select count(*) into cnt from public.suppliers where name=new.party_name and is_active=true;
   if cnt=1 then select id into sid from public.suppliers where name=new.party_name and is_active=true; new.supplier_id:=sid; end if;
 end if;
 return new;
end $$;
drop trigger if exists invoices_link_party on public.invoices;
create trigger invoices_link_party before insert or update of invoice_type,party_name,return_direction on public.invoices for each row execute function public.link_invoice_party();
insert into public.customers(name)
select v from (values
('احمد قطب'),
('ابو يحيى'),
('خالد محمود'),
('محمد الروبى'),
('ابانوب الخواجة'),
('محمد الهلالى'),
('ميخائيل'),
('رامى البدرى'),
('عماد المرج'),
('ابو جنى الاسكندية'),
('احمد عابدين'),
('احمد عبد الباسط'),
('عبد الحليم تبع عبد الباسط'),
('احمد عيسى'),
('رمضان تبع احمد عيسي'),
('ابو تميم السورى'),
('ميدو المنوفى'),
('الشيخ احمد القنطرة'),
('الشيخ حسن القنطرة'),
('يحى السورى'),
('بشار السورى'),
('حسام البدرى'),
('رائد  حلوان'),
('رامز الوراق'),
('مكتب العوضى جديد'),
('محمود حلمى'),
('محمد السامولى'),
('احمد رمضان - تبع كمال'),
('كمال المحلة'),
('سعود -محلة سلكا'),
('سيد سلكا المنصورة'),
('على حاتم سلكا'),
('احمد العراقى'),
('محمود الجوكر'),
('شحته الوراق'),
('ميدو تبع شحته'),
('بهاء الوراق'),
('احمد مؤمن'),
('اسماعيل النمر'),
('محمود الجمل'),
('ابو جبل'),
('محب شبرا'),
('عماد الخصوص'),
('سعيد عبد الظاهر'),
('محمد عبد الكريم حلوان'),
('ابراهيم الحديدى'),
('سامح - حلوان'),
('ابو اصاله'),
('يوسف - مغسول'),
('محمود الحسينى'),
('وليد الذوق'),
('قطامش'),
('محمد البليسي'),
('جمال فرغلى'),
('مصطفى اسو دار السلام'),
('صلاح فؤاد'),
('حمزة هلال'),
('اسلام بدرشين -مزروعة'),
('حمو خلف حلوان'),
('محمد عادل الزوامل'),
('سيد تبع الروش'),
('محمد المحلة'),
('محمد الصعيدى مغسول'),
('الشيخ محمد الصعيدى'),
('ايمن  مصنع بولو'),
('فارس المنشية'),
('سمير الوراق'),
('حسين حمزة'),
('مايكل ادوارد'),
('اسامه عبد العظيم'),
('احمد عبد الله'),
('الشيخ خالد صلاح'),
('سامى سالم   -خيط'),
('احمد يحى'),
('عربى'),
('كارم فوده - الاسكندرية'),
('ابراهيم دار السلام'),
('مكتب العوض'),
('حسن الوراق'),
('سامح جريس'),
('تامر ادوارد'),
('ابرا هيم عبد العظيم'),
('عبد العزيز دار السلام'),
('سامى رؤف'),
('عبد الله تبع الصعيدى'),
('حمادة الفيوم'),
('عماد شبرا'),
('رامى جميل'),
('احمد عبد العظيم'),
('هشام كفر الشيخ'),
('احمد الامين'),
('حسين البدرشين'),
('علاء مكتب حبيبة فرحات'),
('حسن ابو خالد'),
('احمد قلما'),
('طارق الحديدى'),
('عبده الاسكندرية'),
('محمود البوب حلوان'),
('محمد معوض'),
('عمرو شرويده'),
('اسلام بدرشين'),
('ابانوب جمال'),
('بسيس   خيط'),
('حسام تبع صلاح'),
('محمود جاد'),
('سالم الوراق'),
('ابو ماهر'),
('اسامه الاسكندرية'),
('اسلام المنشية'),
('اسلام -الزاويا'),
('محمد بدرشين'),
('احمد حسن قها'),
('عبده سليمه-سلكا'),
('حسن عصام -'),
('حساب رائد  ومحمود'),
('محمود تبع السورى'),
('اسلام دار السلام'),
('جو المنصورة'),
('ابو سيف'),
('محمد عسكر'),
('محمد الافندى'),
('مصطفى - ميلتون'),
('خالد اخو حسام'),
('علاء الوراق'),
('هشام ميلتون-تبع صلاح'),
('عمرو عبده منشيه'),
('سعيد تبع اسامة عبدالعظيم'),
('ابو نجيب -جسر السويس'),
('زياد عزوز'),
('احمد سعيد -الروبى'),
('خالد زاويا'),
('عاطف الشام - الخصوص'),
('ابو اصالة تبع حسين'),
('طه بلبيس'),
('محمود ربيع ترجا'),
('بشوى'),
('محمد سعد')
) as seed(v)
where not exists (select 1 from public.customers c where c.name=seed.v);
