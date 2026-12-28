create or replace function private.archive_reseller_inventory(p_inventory_id uuid)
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

  update public.reseller_inventory
  set status = 'archived', updated_at = now()
  where id = p_inventory_id
    and reseller_id = v_user
    and status = 'available';

  get diagnostics v_updated = row_count;
  if v_updated <> 1 then
    raise exception 'Somente produtos disponíveis na sua revenda podem ser arquivados.';
  end if;

  return 'archived';
end;
$function$;

create or replace function private.confirm_reseller_inventory_received(p_inventory_id uuid)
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

  update public.reseller_inventory
  set status = 'available', updated_at = now()
  where id = p_inventory_id
    and reseller_id = v_user
    and status = 'awaiting_delivery'
    and retail_price is not null
    and retail_price >= cost_price;

  get diagnostics v_updated = row_count;
  if v_updated <> 1 then
    raise exception 'Defina um preço de venda igual ou maior ao custo antes de confirmar o recebimento.';
  end if;

  return 'available';
end;
$function$;

create or replace function public.archive_reseller_inventory(p_inventory_id uuid)
returns text
language sql
security invoker
set search_path = ''
as $function$
  select private.archive_reseller_inventory(p_inventory_id);
$function$;

create or replace function public.confirm_reseller_inventory_received(p_inventory_id uuid)
returns text
language sql
security invoker
set search_path = ''
as $function$
  select private.confirm_reseller_inventory_received(p_inventory_id);
$function$;

grant usage on schema private to authenticated, service_role;

revoke all on function private.archive_reseller_inventory(uuid) from public, anon, authenticated, service_role;
revoke all on function private.confirm_reseller_inventory_received(uuid) from public, anon, authenticated, service_role;
grant execute on function private.archive_reseller_inventory(uuid) to authenticated, service_role;
grant execute on function private.confirm_reseller_inventory_received(uuid) to authenticated, service_role;

revoke all on function public.archive_reseller_inventory(uuid) from public, anon, authenticated, service_role;
revoke all on function public.confirm_reseller_inventory_received(uuid) from public, anon, authenticated, service_role;
grant execute on function public.archive_reseller_inventory(uuid) to authenticated, service_role;
grant execute on function public.confirm_reseller_inventory_received(uuid) to authenticated, service_role;
