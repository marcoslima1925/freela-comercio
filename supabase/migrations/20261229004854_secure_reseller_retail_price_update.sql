create or replace function private.set_reseller_inventory_retail_price(
  p_inventory_id uuid,
  p_retail_price numeric
)
returns text
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_user uuid := auth.uid();
  v_updated integer;
begin
  if v_user is null then
    raise exception 'Entre na sua conta.';
  end if;

  if p_retail_price is null or p_retail_price < 0 then
    raise exception 'Informe um preço de revenda válido.';
  end if;

  update public.reseller_inventory
  set retail_price = p_retail_price,
      updated_at = now()
  where id = p_inventory_id
    and reseller_id = v_user
    and status in ('awaiting_delivery', 'available')
    and p_retail_price >= cost_price;

  get diagnostics v_updated = row_count;
  if v_updated <> 1 then
    raise exception 'Preço deve ser igual ou maior ao custo e o item precisa pertencer à sua revenda.';
  end if;

  return 'updated';
end;
$function$;

create or replace function public.set_reseller_inventory_retail_price(
  p_inventory_id uuid,
  p_retail_price numeric
)
returns text
language sql
security invoker
set search_path = ''
as $function$
  select private.set_reseller_inventory_retail_price(p_inventory_id, p_retail_price);
$function$;

grant usage on schema private to authenticated, service_role;

revoke all on function private.set_reseller_inventory_retail_price(uuid, numeric) from public, anon, authenticated, service_role;
grant execute on function private.set_reseller_inventory_retail_price(uuid, numeric) to authenticated, service_role;

revoke all on function public.set_reseller_inventory_retail_price(uuid, numeric) from public, anon, authenticated, service_role;
grant execute on function public.set_reseller_inventory_retail_price(uuid, numeric) to authenticated, service_role;
