-- Etapas de precio y venta en puerta · Ficoa Beer Garden
-- Ejecutar DESPUÉS de eventos.sql y eventos-foto.sql, completo, en Supabase → SQL Editor.
-- No borra nada. Los eventos ya creados siguen funcionando igual.
--
-- Etapas: los tipos con el mismo "grupo" se venden en orden (Preventa → 2.ª etapa → Día del evento).
-- Una etapa se cierra cuando se agota su cupo o llega su fecha "hasta", lo que pase primero;
-- entonces se abre la siguiente. "solo_puerta" = no se vende online, solo desde el panel.

alter table beerclub.tipos_entrada add column if not exists grupo int;
alter table beerclub.tipos_entrada add column if not exists hasta timestamptz;
alter table beerclub.tipos_entrada add column if not exists solo_puerta boolean not null default false;
alter table beerclub.pedidos add column if not exists canal text not null default 'online';
alter table beerclub.pedidos add column if not exists metodo text;

-- ─── Internas ─────────────────────────────────────────────
create or replace function beerclub._vendidas(p_tipo int)
returns int language sql stable security definer set search_path = '' as $$
  select count(*)::int from beerclub.entradas where tipo_id = p_tipo and estado <> 'anulada';
$$;

-- Estado de un tipo: vigente · proxima · agotada · cerrada · puerta
create or replace function beerclub._etapa(p_tipo int)
returns json language plpgsql stable security definer set search_path = '' as $$
declare t beerclub.tipos_entrada; b beerclub.tipos_entrada;
begin
  select * into t from beerclub.tipos_entrada where id = p_tipo;
  if t.solo_puerta then return json_build_object('estado', 'puerta'); end if;
  if t.cupo is not null and beerclub._vendidas(t.id) >= t.cupo then return json_build_object('estado', 'agotada'); end if;
  if t.hasta is not null and t.hasta <= now() then return json_build_object('estado', 'cerrada'); end if;
  if t.grupo is not null then
    select * into b from beerclub.tipos_entrada x
    where x.evento_id = t.evento_id and x.grupo = t.grupo and x.orden < t.orden and not x.solo_puerta
      and not ((x.cupo is not null and beerclub._vendidas(x.id) >= x.cupo) or (x.hasta is not null and x.hasta <= now()))
    order by x.orden desc limit 1;
    if b.id is not null then return json_build_object('estado', 'proxima', 'abre', b.hasta, 'tras', b.nombre); end if;
  end if;
  return json_build_object('estado', 'vigente');
end $$;

-- ─── Agenda pública con etapas ────────────────────────────
create or replace function beerclub.eventos_publicos()
returns json language sql stable security definer set search_path = '' as $$
  select coalesce(json_agg(e order by e.fecha), '[]'::json) from (
    select ev.id, ev.slug, ev.nombre, ev.fecha, ev.descripcion, ev.foto_url,
      (select coalesce(json_agg(json_build_object('id', t.id, 'nombre', t.nombre, 'precio', t.precio,
          'disponibles', case when t.cupo is null then null else greatest(0, t.cupo - beerclub._vendidas(t.id)) end,
          'estado', s->>'estado', 'abre', s->'abre', 'tras', s->>'tras', 'hasta', t.hasta)
          order by t.orden, t.precio), '[]'::json)
       from beerclub.tipos_entrada t, lateral (select beerclub._etapa(t.id) as s) z
       where t.evento_id = ev.id) as tipos
    from beerclub.eventos ev
    where ev.activo and ev.fecha > now() - interval '12 hours') e;
$$;

-- Compra online: solo la etapa vigente
create or replace function beerclub.comprar_entradas(p_evento int, p_nombre text, p_telefono text,
                                                     p_items json, p_token_club text default null)
returns text language plpgsql security definer set search_path = '' as $$
declare v_cli uuid; v_tel text; v_nom text; v_ped bigint; v_tok text; v_ref text;
        v_total numeric := 0; v_cant int := 0; v_n int := 0; v_q int; v_usadas int;
        it json; t beerclub.tipos_entrada;
begin
  if not exists (select 1 from beerclub.eventos where id = p_evento and activo and fecha > now() - interval '12 hours') then
    raise exception 'Este evento ya no está a la venta';
  end if;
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
  insert into beerclub.pedidos (evento_id, cliente_id, nombre, telefono, ref)
  values (p_evento, v_cli, v_nom, v_tel, v_ref) returning id, token into v_ped, v_tok;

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

-- ─── Admin: crear evento con etapas ───────────────────────
-- p_tipos: [{"nombre":"General · Preventa","precio":10,"cupo":50,"grupo":1,"hasta":"2026-10-24T23:59:00Z"}, …]
create or replace function beerclub.crear_evento(p_nombre text, p_fecha timestamptz, p_descripcion text,
                                                 p_datos_pago text, p_tipos json, p_foto text default null)
returns text language plpgsql security definer set search_path = '' as $$
declare v_id int; v_slug text; it json; v_o int := 0;
begin
  if not beerclub.es_staff('admin') then raise exception 'Solo admin'; end if;
  if length(trim(coalesce(p_nombre, ''))) < 3 then raise exception 'Escribe el nombre del evento'; end if;
  if length(trim(coalesce(p_datos_pago, ''))) < 10 then raise exception 'Faltan los datos de la cuenta para transferir'; end if;
  if json_array_length(coalesce(p_tipos, '[]'::json)) = 0 then raise exception 'Agrega al menos un tipo de entrada'; end if;
  v_slug := trim(both '-' from regexp_replace(lower(translate(p_nombre, 'ÁÉÍÓÚÜÑáéíóúüñ', 'AEIOUUNaeiouun')), '[^a-z0-9]+', '-', 'g'));
  v_slug := left(v_slug, 40) || '-' || to_char(p_fecha at time zone 'America/Guayaquil', 'DDMM');
  if exists (select 1 from beerclub.eventos where slug = v_slug) then v_slug := v_slug || '-' || substr(md5(random()::text), 1, 3); end if;
  insert into beerclub.eventos (slug, nombre, fecha, descripcion, datos_pago, foto_url)
  values (v_slug, trim(p_nombre), p_fecha, nullif(trim(coalesce(p_descripcion, '')), ''), trim(p_datos_pago), p_foto)
  returning id into v_id;
  for it in select * from json_array_elements(p_tipos) loop
    v_o := v_o + 1;
    insert into beerclub.tipos_entrada (evento_id, nombre, precio, cupo, orden, grupo, hasta, solo_puerta)
    values (v_id, trim(it->>'nombre'), (it->>'precio')::numeric, nullif(it->>'cupo', '')::int, v_o,
            nullif(it->>'grupo', '')::int, nullif(it->>'hasta', '')::timestamptz, coalesce((it->>'solo_puerta')::boolean, false));
  end loop;
  return v_slug;
end $$;

-- ─── Staff: tipos con su estado (para vender en puerta) ───
create or replace function beerclub.tipos_staff(p_evento int)
returns json language plpgsql stable security definer set search_path = '' as $$
begin
  if not beerclub.es_staff() then raise exception 'Solo personal autorizado'; end if;
  return coalesce((select json_agg(json_build_object('id', t.id, 'nombre', t.nombre, 'precio', t.precio,
      'disponibles', case when t.cupo is null then null else greatest(0, t.cupo - beerclub._vendidas(t.id)) end,
      'estado', beerclub._etapa(t.id)->>'estado') order by t.orden)
    from beerclub.tipos_entrada t where t.evento_id = p_evento), '[]'::json);
end $$;

-- Venta en puerta: queda pagada y la persona entra en el mismo paso
create or replace function beerclub.venta_puerta(p_evento int, p_items json, p_metodo text,
                                                 p_nombre text default null, p_telefono text default null)
returns json language plpgsql security definer set search_path = '' as $$
declare v_cli uuid; v_tel text; v_nom text; v_ped bigint; v_ref text; v_ev text;
        v_total numeric := 0; v_cant int := 0; v_n int := 0; v_q int; v_usadas int; v_pts int := 0;
        it json; t beerclub.tipos_entrada;
begin
  if not beerclub.es_staff() then raise exception 'Solo personal autorizado'; end if;
  if p_metodo not in ('efectivo', 'transferencia') then raise exception 'Elige cómo pagó'; end if;
  select nombre into v_ev from beerclub.eventos where id = p_evento;
  if v_ev is null then raise exception 'Evento no encontrado'; end if;
  v_tel := regexp_replace(coalesce(p_telefono, ''), '\D', '', 'g');
  if v_tel <> '' and length(v_tel) < 10 then raise exception 'Número de celular inválido'; end if;
  if v_tel <> '' then select id, nombre into v_cli, v_nom from beerclub.clientes where telefono = v_tel; end if;
  v_nom := coalesce(nullif(trim(coalesce(p_nombre, '')), ''), v_nom, 'Venta en puerta');

  loop
    v_ref := upper(substr(md5(random()::text), 1, 6));
    exit when not exists (select 1 from beerclub.pedidos where ref = v_ref);
  end loop;
  insert into beerclub.pedidos (evento_id, cliente_id, nombre, telefono, ref, estado, pagado_en, staff_id, canal, metodo)
  values (p_evento, v_cli, v_nom, v_tel, v_ref, 'pagado', now(), auth.uid(), 'puerta', p_metodo) returning id into v_ped;

  for it in select * from json_array_elements(p_items) loop
    v_q := (it->>'cantidad')::int;
    continue when v_q is null or v_q <= 0;
    select * into t from beerclub.tipos_entrada where id = (it->>'tipo')::int and evento_id = p_evento for update;
    if t.id is null then raise exception 'Tipo de entrada no válido'; end if;
    if t.cupo is not null then
      v_usadas := beerclub._vendidas(t.id);
      if v_usadas + v_q > t.cupo then
        raise exception 'Solo quedan % entradas %', greatest(0, t.cupo - v_usadas), t.nombre;
      end if;
    end if;
    for i in 1..v_q loop
      v_n := v_n + 1;
      insert into beerclub.entradas (pedido_id, tipo_id, n, estado, usado_en, usado_por)
      values (v_ped, t.id, v_n, 'usada', now(), auth.uid());
    end loop;
    v_total := v_total + t.precio * v_q;
    v_cant := v_cant + v_q;
  end loop;
  if v_cant = 0 then raise exception 'Elige al menos una entrada'; end if;
  if v_cant > 20 then raise exception 'Máximo 20 entradas por venta'; end if;
  update beerclub.pedidos set total = v_total where id = v_ped;
  if v_cli is not null and v_total > 0 then
    v_pts := floor(v_total * 10);
    insert into beerclub.movimientos (cliente_id, staff_id, tipo, puntos, nota)
    values (v_cli, auth.uid(), 'bono', v_pts, 'Entradas en puerta · ' || v_ev);
  end if;
  return json_build_object('nombre', v_nom, 'cantidad', v_cant, 'total', v_total, 'puntos', v_pts, 'ref', v_ref);
end $$;

-- Pagos del evento: ahora dice si fue online o en puerta, y cómo pagó
create or replace function beerclub.pedidos_evento(p_evento int)
returns json language plpgsql stable security definer set search_path = '' as $$
begin
  if not beerclub.es_staff() then raise exception 'Solo personal autorizado'; end if;
  return coalesce((select json_agg(json_build_object(
      'id', p.id, 'ref', p.ref, 'nombre', p.nombre, 'telefono', p.telefono, 'total', p.total, 'estado', p.estado,
      'token', p.token, 'socio', p.cliente_id is not null, 'creado_en', p.creado_en, 'pagado_en', p.pagado_en,
      'canal', p.canal, 'metodo', p.metodo,
      'entradas', (select json_agg(json_build_object('id', x.id, 'n', x.n, 'tipo', t.nombre, 'estado', x.estado, 'usado_en', x.usado_en) order by x.n)
                   from beerclub.entradas x join beerclub.tipos_entrada t on t.id = x.tipo_id where x.pedido_id = p.id))
    order by p.creado_en desc)
    from beerclub.pedidos p where p.evento_id = p_evento and p.estado <> 'anulado'), '[]'::json);
end $$;

-- ─── Permisos ─────────────────────────────────────────────
revoke execute on function beerclub._vendidas(int), beerclub._etapa(int) from public, anon, authenticated;
revoke execute on function beerclub.tipos_staff(int), beerclub.venta_puerta(int,json,text,text,text) from public, anon;
grant execute on function beerclub.tipos_staff(int), beerclub.venta_puerta(int,json,text,text,text) to authenticated;
grant execute on function beerclub.eventos_publicos(), beerclub.comprar_entradas(int,text,text,json,text) to anon, authenticated;
