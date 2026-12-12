-- Actividad del equipo: cuántas acciones hizo cada persona (sin datos de clientes).
-- Correr una sola vez en Supabase → SQL Editor.

create or replace function beerclub.actividad_equipo(p_desde timestamptz)
returns json language plpgsql stable security definer set search_path = '' as $$
begin
  if not beerclub.es_staff('admin') then raise exception 'Solo admin'; end if;
  return coalesce((select json_agg(x order by x.total desc, x.nombre) from (
    select s.nombre, s.activo,
           a.puntos, a.premios, a.pagos, a.ventas, a.escaneos,
           a.puntos + a.premios + a.pagos + a.ventas + a.escaneos as total
    from beerclub.staff s
    cross join lateral (select
      (select count(*) from beerclub.movimientos m where m.staff_id = s.auth_id and m.tipo = 'compra' and m.creado_en >= p_desde)::int as puntos,
      (select count(*) from beerclub.canjes c where c.staff_id = s.auth_id and c.usado_en >= p_desde)::int as premios,
      (select count(*) from beerclub.pedidos p where p.staff_id = s.auth_id and p.canal = 'online' and p.pagado_en >= p_desde)::int as pagos,
      (select count(*) from beerclub.pedidos p where p.staff_id = s.auth_id and p.canal = 'puerta' and p.pagado_en >= p_desde)::int as ventas,
      (select count(*) from beerclub.entradas e join beerclub.pedidos p on p.id = e.pedido_id
        where e.usado_por = s.auth_id and p.canal = 'online' and e.usado_en >= p_desde)::int as escaneos
    ) a
  ) x), '[]'::json);
end $$;

revoke execute on function beerclub.actividad_equipo(timestamptz) from public, anon;
grant execute on function beerclub.actividad_equipo(timestamptz) to authenticated;
