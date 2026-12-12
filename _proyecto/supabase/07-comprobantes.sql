-- Comprobantes de transferencia subidos por el cliente en su pedido (agenda.html).
-- Correr una sola vez en Supabase → SQL Editor.

alter table beerclub.pedidos add column if not exists comprobante_path text;
alter table beerclub.pedidos add column if not exists comprobante_nota text;
alter table beerclub.pedidos add column if not exists comprobante_en  timestamptz;

-- Carpeta privada: solo el personal ve las fotos. Máx. 5 MB por foto.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('comprobantes', 'comprobantes', false, 5242880, array['image/jpeg','image/png','image/webp','image/heic','image/heif'])
on conflict (id) do update set public = false, file_size_limit = excluded.file_size_limit, allowed_mime_types = excluded.allowed_mime_types;

-- ¿El token es de un pedido pendiente? (lo usa la regla de subida)
create or replace function beerclub._pedido_pendiente(p_token text)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (select 1 from beerclub.pedidos where token::text = p_token and estado = 'pendiente');
$$;

drop policy if exists "cliente sube comprobante" on storage.objects;
create policy "cliente sube comprobante" on storage.objects for insert to anon, authenticated
  with check (bucket_id = 'comprobantes' and beerclub._pedido_pendiente((storage.foldername(name))[1]));

drop policy if exists "staff ve comprobantes" on storage.objects;
create policy "staff ve comprobantes" on storage.objects for select to authenticated
  using (bucket_id = 'comprobantes' and beerclub.es_staff());

drop policy if exists "admin borra comprobantes" on storage.objects;
create policy "admin borra comprobantes" on storage.objects for delete to authenticated
  using (bucket_id = 'comprobantes' and beerclub.es_staff('admin'));

-- Cliente: registra la foto subida o, si no tiene captura, el banco y número de comprobante
create or replace function beerclub.enviar_comprobante(p_token text, p_path text, p_nota text)
returns void language plpgsql security definer set search_path = '' as $$
declare v_id bigint;
begin
  select id into v_id from beerclub.pedidos where token::text = p_token and estado = 'pendiente';
  if v_id is null then raise exception 'Este pedido ya no está pendiente'; end if;
  if p_path is not null and p_path not like p_token || '/%' then raise exception 'Archivo no válido'; end if;
  if p_path is null and length(trim(coalesce(p_nota, ''))) < 4 then raise exception 'Escribe el banco y el número de comprobante'; end if;
  if length(coalesce(p_nota, '')) > 160 then raise exception 'El texto es muy largo'; end if;
  update beerclub.pedidos set
    comprobante_path = coalesce(p_path, comprobante_path),
    comprobante_nota = coalesce(nullif(trim(coalesce(p_nota, '')), ''), comprobante_nota),
    comprobante_en = now()
  where id = v_id;
end $$;

create or replace function beerclub.mi_comprobante(p_token text)
returns json language sql stable security definer set search_path = '' as $$
  select json_build_object('foto', comprobante_path is not null, 'nota', comprobante_nota, 'en', comprobante_en)
  from beerclub.pedidos where token::text = p_token;
$$;

-- Pagos del evento: ahora incluye cédula y comprobante
create or replace function beerclub.pedidos_evento(p_evento int)
returns json language plpgsql stable security definer set search_path = '' as $$
begin
  if not beerclub.es_staff() then raise exception 'Solo personal autorizado'; end if;
  return coalesce((select json_agg(json_build_object(
      'id', p.id, 'ref', p.ref, 'nombre', p.nombre, 'telefono', p.telefono, 'cedula', p.cedula, 'total', p.total, 'estado', p.estado,
      'token', p.token, 'socio', p.cliente_id is not null, 'creado_en', p.creado_en, 'pagado_en', p.pagado_en,
      'canal', p.canal, 'metodo', p.metodo,
      'comprobante', p.comprobante_path, 'comprobante_nota', p.comprobante_nota, 'comprobante_en', p.comprobante_en,
      'entradas', (select json_agg(json_build_object('id', x.id, 'n', x.n, 'tipo', t.nombre, 'estado', x.estado, 'usado_en', x.usado_en) order by x.n)
                   from beerclub.entradas x join beerclub.tipos_entrada t on t.id = x.tipo_id where x.pedido_id = p.id))
    order by p.creado_en desc)
    from beerclub.pedidos p where p.evento_id = p_evento and p.estado <> 'anulado'), '[]'::json);
end $$;

-- Admin: cuánto espacio ocupan y cuáles son de eventos que ya pasaron
create or replace function beerclub.comprobantes_uso()
returns json language plpgsql stable security definer set search_path = '' as $$
begin
  if not beerclub.es_staff('admin') then raise exception 'Solo admin'; end if;
  return (
    with o as (
      select o.name, coalesce((o.metadata->>'size')::bigint, 0) as b,
             exists (select 1 from beerclub.pedidos p join beerclub.eventos e on e.id = p.evento_id
                     where p.token::text = (storage.foldername(o.name))[1] and e.fecha < now() - interval '1 day') as viejo
      from storage.objects o where o.bucket_id = 'comprobantes'
    )
    select json_build_object(
      'total', count(*), 'mb', round(coalesce(sum(b), 0) / 1048576.0, 1),
      'viejos', count(*) filter (where viejo), 'mb_viejos', round(coalesce(sum(b) filter (where viejo), 0) / 1048576.0, 1),
      'paths', coalesce(json_agg(name) filter (where viejo), '[]'::json))
    from o);
end $$;

-- Admin: después de borrar las fotos, limpia la referencia en los pedidos
create or replace function beerclub.marcar_comprobantes_borrados(p_paths text[])
returns void language plpgsql security definer set search_path = '' as $$
begin
  if not beerclub.es_staff('admin') then raise exception 'Solo admin'; end if;
  update beerclub.pedidos set comprobante_path = null where comprobante_path = any(p_paths);
end $$;

revoke execute on function beerclub._pedido_pendiente(text), beerclub.enviar_comprobante(text, text, text),
  beerclub.mi_comprobante(text), beerclub.comprobantes_uso(), beerclub.marcar_comprobantes_borrados(text[]) from public;
grant execute on function beerclub._pedido_pendiente(text), beerclub.enviar_comprobante(text, text, text),
  beerclub.mi_comprobante(text) to anon, authenticated;
grant execute on function beerclub.comprobantes_uso(), beerclub.marcar_comprobantes_borrados(text[]) to authenticated;
