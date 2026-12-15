-- Product catalog foundation seeded from owner-provided 2026 price sheets.
-- This migration was applied to project penhshvoonqdwrmjvgwl on 2026-12-15.
-- All product inventory remains explicitly uninitialized; current_stock=0 is NOT a verified count.

begin;
alter table public.products
  add column if not exists product_family text,
  add column if not exists color text,
  add column if not exists attributes jsonb not null default '{}'::jsonb,
  add column if not exists reference_price numeric(14,2),
  add column if not exists reference_price_unit text,
  add column if not exists reference_price_effective_date date,
  add column if not exists inventory_state text not null default 'uninitialized';
alter table public.products drop constraint if exists products_inventory_state_check;
alter table public.products add constraint products_inventory_state_check
  check (inventory_state in ('uninitialized','counted','verified'));
alter table public.products drop constraint if exists products_reference_price_unit_check;
alter table public.products add constraint products_reference_price_unit_check
  check (reference_price_unit is null or reference_price_unit in ('meter','kg','piece','roll','other'));

create table if not exists public.product_colors (
 id uuid primary key default gen_random_uuid(),
 name text not null unique,
 is_active boolean not null default true,
 created_at timestamptz not null default now()
);
alter table public.product_colors enable row level security;
drop policy if exists product_colors_read_authenticated on public.product_colors;
create policy product_colors_read_authenticated on public.product_colors
 for select to authenticated using (public.current_role() = any(array['admin','warehouse','accountant']));
drop policy if exists product_colors_manage_staff on public.product_colors;
create policy product_colors_manage_staff on public.product_colors
 for all to authenticated using (public.current_role() = any(array['admin','warehouse']))
 with check (public.current_role() = any(array['admin','warehouse']));
grant select,insert,update,delete on public.product_colors to authenticated;

insert into public.product_colors(name) values
 ('أسود'),('شانيه'),('أبيض'),('أوف وايت'),('بني'),('برجندي'),('نبيتي'),('أحمر'),
 ('بيج'),('روز'),('زيتى'),('زيتى غ'),('أخضر'),('بطيخى'),('فوشيا'),('كحلي')
on conflict(name) do nothing;

insert into public.products(item_code,item_name,unit,current_stock,min_stock,product_family,attributes,reference_price,reference_price_unit,reference_price_effective_date,inventory_state)
values
 ('FAB-AMR-THABIT','أمريكي ثابت','meter',0,0,'fabric','{"width":180,"ounces":11.5,"shrinkage_length":4,"shrinkage_width":0}'::jsonb,168,'meter','2026-10-31','uninitialized'),
 ('FAB-AMR-LYCRA','أمريكي ليكرا','meter',0,0,'fabric','{"width":163,"ounces":12.5,"shrinkage_length":2,"shrinkage_width":10}'::jsonb,165,'meter','2026-10-31','uninitialized'),
 ('FAB-CHN-T1','صيني T1','meter',0,0,'fabric','{"width":180,"ounces":12.5,"shrinkage_length":5,"shrinkage_width":0}'::jsonb,170,'meter','2026-10-31','uninitialized'),
 ('FAB-IND-THABIT','هندي ثابت','meter',0,0,'fabric','{"width":190,"ounces":11,"shrinkage_length":2,"shrinkage_width":0}'::jsonb,168,'meter','2026-10-31','uninitialized'),
 ('FAB-IND-LYCRA','هندي ليكرا','meter',0,0,'fabric','{"width":190,"ounces":11,"shrinkage_length":0,"shrinkage_width":3}'::jsonb,160,'meter','2026-10-31','uninitialized'),
 ('FAB-IND-KAZEN','هندي كازين','meter',0,0,'fabric','{"width":170,"ounces":7.5,"shrinkage_length":2,"shrinkage_width":0}'::jsonb,135,'meter','2026-10-31','uninitialized'),
 ('FAB-MILTON-SPONGE','ميلتون قطن - سفنجي','kg',0,0,'fabric','{}'::jsonb,335,'kg','2026-10-31','uninitialized'),
 ('FAB-MILTON-TOWEL','ميلتون قطن فوطة','kg',0,0,'fabric','{}'::jsonb,310,'kg','2026-10-31','uninitialized'),
 ('FAB-RIB','ريب','kg',0,0,'fabric','{"color_set":"milton"}'::jsonb,null,'kg',null,'uninitialized'),
 ('ZIP-08','سوستة مقاس 8','piece',0,0,'zipper','{"size":8}'::jsonb,3,'piece','2026-10-31','uninitialized'),
 ('ZIP-10','سوستة مقاس 10','piece',0,0,'zipper','{"size":10}'::jsonb,3.5,'piece','2026-10-31','uninitialized'),
 ('ZIP-12','سوستة مقاس 12','piece',0,0,'zipper','{"size":12}'::jsonb,4,'piece','2026-10-31','uninitialized'),
 ('ZIP-14','سوستة مقاس 14','piece',0,0,'zipper','{"size":14}'::jsonb,4.5,'piece','2026-10-31','uninitialized'),
 ('ZIP-16','سوستة مقاس 16','piece',0,0,'zipper','{"size":16}'::jsonb,4.75,'piece','2026-10-31','uninitialized')
on conflict(item_code) do nothing;
commit;
