-- Nueva escala de puntos: 2 pts por cada $10 (0,2 pts por $1, proporcional: $15 = 3 pts).
-- Sin niveles ni multiplicador. Bono de bienvenida y por invitar a un amigo: 2 pts.
-- Los saldos actuales y el costo de los premios no se tocan.
-- Correr una sola vez en Supabase → SQL Editor.

-- Consumo en el local
create or replace function beerclub.sumar_puntos(p_qr text, p_monto numeric, p_ticket text default null)
returns json language plpgsql security definer set search_path = '' as $$
declare v_cli uuid; v_pts int; v_saldo int;
begin
  if not beerclub.es_staff('mesero') then raise exception 'Solo personal autorizado'; end if;
  if p_monto <= 0 or p_monto > 1000 then raise exception 'Monto fuera de rango'; end if;

  select id into v_cli from beerclub.clientes where qr_token = p_qr;
  if v_cli is null then raise exception 'QR no válido'; end if;

  if exists (select 1 from beerclub.movimientos where cliente_id = v_cli and tipo = 'compra'
             and creado_en > now() - interval '10 minutes') then
    raise exception 'Este cliente ya sumó puntos hace menos de 10 minutos';
  end if;

  v_pts := floor(p_monto * 0.2);
  insert into beerclub.movimientos (cliente_id, staff_id, tipo, monto_compra, puntos, ref_ticket)
  values (v_cli, auth.uid(), 'compra', p_monto, v_pts, p_ticket);

  select puntos into v_saldo from beerclub.saldos where cliente_id = v_cli;
  return json_build_object('puntos_sumados', v_pts, 'saldo', v_saldo, 'nivel', null,
                           'cliente', (select nombre from beerclub.clientes where id = v_cli));
end $$;

-- Registro: 2 pts de bienvenida y 2 pts para quien lo invitó
create or replace function beerclub.registrar_cliente(p_nombre text, p_telefono text, p_pin text,
                                                      p_fecha_nac date default null,
                                                      p_acepta_whatsapp boolean default true,
                                                      p_codigo_referido text default null)
returns text language plpgsql security definer set search_path = '' as $$
declare v_id uuid; v_tel text; v_ref uuid; v_token text;
begin
  v_tel := regexp_replace(p_telefono, '\D', '', 'g');
  if length(v_tel) < 10 then raise exception 'Número de celular inválido'; end if;
  if p_pin !~ '^\d{4}$' then raise exception 'El PIN debe tener 4 dígitos'; end if;
  if length(trim(p_nombre)) < 2 then raise exception 'Escribe tu nombre'; end if;
  if exists (select 1 from beerclub.clientes where telefono = v_tel) then
    raise exception 'Este celular ya está registrado. Entra con tu PIN';
  end if;

  if p_codigo_referido is not null then
    select id into v_ref from beerclub.clientes where left(qr_token,6) = lower(p_codigo_referido);
  end if;

  insert into beerclub.clientes (telefono, pin_hash, nombre, fecha_nac, acepta_whatsapp, referido_por)
  values (v_tel, extensions.crypt(p_pin, extensions.gen_salt('bf')), trim(p_nombre), p_fecha_nac, p_acepta_whatsapp, v_ref)
  returning id, qr_token into v_id, v_token;

  insert into beerclub.movimientos (cliente_id, tipo, puntos, nota) values (v_id, 'bono', 2, 'Bienvenida');
  if v_ref is not null then
    insert into beerclub.movimientos (cliente_id, tipo, puntos, nota) values (v_ref, 'bono', 2, 'Amigo referido');
  end if;
  return v_token;
end $$;

-- Entradas pagadas por transferencia
create or replace function beerclub.confirmar_pago(p_pedido bigint)
returns json language plpgsql security definer set search_path = '' as $$
declare p beerclub.pedidos; v_ev text; v_pts int := 0;
begin
  if not beerclub.es_staff() then raise exception 'Solo personal autorizado'; end if;
  select * into p from beerclub.pedidos where id = p_pedido for update;
  if p.id is null then raise exception 'Pedido no encontrado'; end if;
  if p.estado = 'pagado' then raise exception 'Este pedido ya estaba confirmado'; end if;
  if p.estado = 'anulado' then raise exception 'Este pedido fue anulado'; end if;
  update beerclub.pedidos set estado = 'pagado', pagado_en = now(), staff_id = auth.uid() where id = p.id;
  update beerclub.entradas set estado = 'valida' where pedido_id = p.id and estado = 'pendiente';
  select nombre into v_ev from beerclub.eventos where id = p.evento_id;
  if p.cliente_id is not null and p.total > 0 then
    v_pts := floor(p.total * 0.2);
    if v_pts > 0 then
      insert into beerclub.movimientos (cliente_id, staff_id, tipo, puntos, nota)
      values (p.cliente_id, auth.uid(), 'bono', v_pts, 'Entradas · ' || v_ev);
    end if;
  end if;
  return json_build_object('nombre', p.nombre, 'telefono', p.telefono, 'token', p.token, 'evento', v_ev, 'puntos', v_pts,
                           'cantidad', (select count(*) from beerclub.entradas where pedido_id = p.id));
end $$;

-- Entradas vendidas en la puerta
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
    v_pts := floor(v_total * 0.2);
    if v_pts > 0 then
      insert into beerclub.movimientos (cliente_id, staff_id, tipo, puntos, nota)
      values (v_cli, auth.uid(), 'bono', v_pts, 'Entradas en puerta · ' || v_ev);
    end if;
  end if;
  return json_build_object('nombre', v_nom, 'cantidad', v_cant, 'total', v_total, 'puntos', v_pts, 'ref', v_ref);
end $$;
