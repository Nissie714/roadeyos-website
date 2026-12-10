-- Run this in the Supabase SQL Editor before publishing the expanded rear-logo colours.
-- It preserves existing clothing orders and the instructor cancellation function.

create or replace function public.submit_clothing_order(p_items jsonb)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_id uuid;
  v_item jsonb;
begin
  if auth.uid() is null then raise exception 'You must be signed in to submit an order.'; end if;
  if jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items) < 1 or jsonb_array_length(p_items) > 20 then
    raise exception 'Choose between one and twenty clothing items.';
  end if;

  for v_item in select value from jsonb_array_elements(p_items)
  loop
    if v_item->>'garment' not in ('Hoodie', 'Crew jumper', 'T-shirt', 'Drop Shoulder T-shirt') then raise exception 'Invalid clothing item.'; end if;
    if v_item->>'garment' = 'Hoodie' and coalesce(v_item->>'hoodie_style', '') not in ('Zip front', 'Overhead') then raise exception 'Choose a hoodie style.'; end if;
    if v_item->>'size' not in ('XS', 'S', 'M', 'L', 'XL', '2XL', '3XL') then raise exception 'Invalid size.'; end if;
    if v_item->>'garment_colour' not in ('Black', 'Hot pink', 'Charcoal', 'White', 'Navy') and not (
      char_length(coalesce(v_item->>'garment_colour', '')) between 1 and 40
      and coalesce(v_item->>'garment_colour_hex', '') ~ '^#[0-9A-F]{6}$'
    ) then raise exception 'Invalid garment colour.'; end if;
    if jsonb_typeof(v_item->'rear_logo') <> 'boolean' then raise exception 'Choose whether you want a rear logo.'; end if;
    if (v_item->>'rear_logo')::boolean and v_item->>'logo_colour' not in ('Black', 'White', 'Pink', 'Hyalographic', 'Camouflage') then raise exception 'Invalid logo colour.'; end if;
  end loop;

  insert into public.clothing_orders (user_id, items) values (auth.uid(), p_items) returning id into v_id;
  return v_id;
end;
$$;

revoke all on function public.submit_clothing_order(jsonb) from public;
grant execute on function public.submit_clothing_order(jsonb) to authenticated;
