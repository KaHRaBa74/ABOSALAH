begin;

-- Promote the owner-provided catalog reference prices to editable default sale prices.
-- Keep products without a supplied price (such as rib) unset for later confirmation.
update public.products
set sale_price = reference_price
where sale_price is null
  and reference_price is not null;

-- Normalize initial hamza/alef variants to bare alef for easier Arabic typing/search.
update public.products
set item_name = regexp_replace(item_name, '^[أإآ]', 'ا')
where item_name ~ '^[أإآ]';

update public.product_colors
set name = regexp_replace(name, '^[أإآ]', 'ا')
where name ~ '^[أإآ]';

commit;
