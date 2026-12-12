-- Cédula en la compra de entradas (Agenda → Tus datos).
-- Correr una sola vez en Supabase → SQL Editor.

alter table beerclub.pedidos add column if not exists cedula text;

drop function if exists beerclub.comprar_entradas(int, text, text, json, text);

create or replace function beerclub.comprar_entradas(p_evento int, p_nombre text, p_telefono text,
                                                     p_items json, p_token_club text default null,
                                                     p_cedula text default null)
returns text language plpgsql security definer set search_path = '' as $$
declare v_cli uuid; v_tel text; v_nom text; v_ced text; v_ped bigint; v_tok text; v_ref text;
        v_total numeric := 0; v_cant int := 0; v_n int := 0; v_q int; v_usadas int;
        it json; t beerclub.tipos_entrada;
begin
  if not exists (select 1 from beerclub.eventos where id = p_evento and activo and fecha > now() - interval '12 hours') then
    raise exception 'Este evento ya no está a la venta';
  end if;
  v_ced := regexp_replace(coalesce(p_cedula, ''), '\D', '', 'g');
  if length(v_ced) <> 10 then raise exception 'La cédula debe tener 10 números'; end if;
  if p_token_club is not null then
    select id, telefono, nombre into v_cli, v_tel, v_nom from beerclub.clientes where qr_token = p_token_club;
  end if;
  if v_cli is null then
    v_tel := regexp_replace(coalesce(p_telefono, ''), '\D', '', 'g');
    v_nom := trim(coalesce(p_nombre, ''));
    if length(v_tel) < 10 then raise exception 'Número de celular inválido'; end if;
    if length(v_nom) < 2 then raise exception 'Escribe tu nombre'; end if;
    select id into v_cli from beerclub.clientes where telefono = v_tel;
  end if;
  if (select count(*) from beerclub.pedidos where telefono = v_tel and evento_id = p_evento and estado = 'pendiente') >= 3 then
    raise exception 'Ya tienes pedidos pendientes de pago. Envía tu comprobante o escríbenos';
  end if;

  loop
    v_ref := upper(substr(md5(random()::text), 1, 6));
    exit when not exists (select 1 from beerclub.pedidos where ref = v_ref);
  end loop;
  insert into beerclub.pedidos (evento_id, cliente_id, nombre, telefono, cedula, ref)
  values (p_evento, v_cli, v_nom, v_tel, v_ced, v_ref) returning id, token into v_ped, v_tok;

  for it in select * from json_array_elements(p_items) loop
    v_q := (it->>'cantidad')::int;
    continue when v_q is null or v_q <= 0;
    select * into t from beerclub.tipos_entrada where id = (it->>'tipo')::int and evento_id = p_evento for update;
    if t.id is null then raise exception 'Tipo de entrada no válido'; end if;
    if beerclub._etapa(t.id)->>'estado' <> 'vigente' then
      raise exception '% ya no está a la venta. Actualiza la página para ver el precio actual', t.nombre;
    end if;
    if t.cupo is not null then
      v_usadas := beerclub._vendidas(t.id);
      if v_usadas + v_q > t.cupo then
        raise exception 'Solo quedan % entradas %', greatest(0, t.cupo - v_usadas), t.nombre;
      end if;
    end if;
    for i in 1..v_q loop
      v_n := v_n + 1;
      insert into beerclub.entradas (pedido_id, tipo_id, n) values (v_ped, t.id, v_n);
    end loop;
    v_total := v_total + t.precio * v_q;
    v_cant := v_cant + v_q;
  end loop;
  if v_cant = 0 then raise exception 'Elige al menos una entrada'; end if;
  if v_cant > 10 then raise exception 'Máximo 10 entradas por pedido'; end if;
  update beerclub.pedidos set total = v_total where id = v_ped;
  return v_tok;
end $$;

-- Pagos del evento: ahora incluye la cédula
create or replace function beerclub.pedidos_evento(p_evento int)
returns json language plpgsql stable security definer set search_path = '' as $$
begin
  if not beerclub.es_staff() then raise exception 'Solo personal autorizado'; end if;
  return coalesce((select json_agg(json_build_object(
      'id', p.id, 'ref', p.ref, 'nombre', p.nombre, 'telefono', p.telefono, 'cedula', p.cedula, 'total', p.total, 'estado', p.estado,
      'token', p.token, 'socio', p.cliente_id is not null, 'creado_en', p.creado_en, 'pagado_en', p.pagado_en,
      'canal', p.canal, 'metodo', p.metodo,
      'entradas', (select json_agg(json_build_object('id', x.id, 'n', x.n, 'tipo', t.nombre, 'estado', x.estado, 'usado_en', x.usado_en) order by x.n)
                   from beerclub.entradas x join beerclub.tipos_entrada t on t.id = x.tipo_id where x.pedido_id = p.id))
    order by p.creado_en desc)
    from beerclub.pedidos p where p.evento_id = p_evento and p.estado <> 'anulado'), '[]'::json);
end $$;

revoke execute on function beerclub.comprar_entradas(int, text, text, json, text, text) from public;
grant execute on function beerclub.comprar_entradas(int, text, text, json, text, text) to anon, authenticated;
