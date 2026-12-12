-- Foto de eventos · Ficoa Beer Garden
-- Ejecutar DESPUÉS de eventos.sql, completo, en Supabase → SQL Editor.
-- Crea la carpeta pública "eventos" en Storage, donde solo el admin puede subir fotos.

alter table beerclub.eventos add column if not exists foto_url text;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('eventos', 'eventos', true, 5242880, array['image/jpeg','image/png','image/webp'])
on conflict (id) do nothing;

drop policy if exists "eventos: admin sube fotos" on storage.objects;
create policy "eventos: admin sube fotos" on storage.objects for insert to authenticated
  with check (bucket_id = 'eventos' and beerclub.es_staff('admin'));
drop policy if exists "eventos: admin borra fotos" on storage.objects;
create policy "eventos: admin borra fotos" on storage.objects for delete to authenticated
  using (bucket_id = 'eventos' and beerclub.es_staff('admin'));

-- crear_evento ahora acepta la foto
drop function if exists beerclub.crear_evento(text, timestamptz, text, text, json);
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
    insert into beerclub.tipos_entrada (evento_id, nombre, precio, cupo, orden)
    values (v_id, trim(it->>'nombre'), (it->>'precio')::numeric, nullif(it->>'cupo', '')::int, v_o);
  end loop;
  return v_slug;
end $$;

-- Cambiar la foto de un evento ya creado
create or replace function beerclub.foto_evento(p_evento int, p_foto text)
returns void language plpgsql security definer set search_path = '' as $$
begin
  if not beerclub.es_staff('admin') then raise exception 'Solo admin'; end if;
  update beerclub.eventos set foto_url = p_foto where id = p_evento;
end $$;

-- La agenda pública y la lista del staff ahora incluyen la foto
create or replace function beerclub.eventos_publicos()
returns json language sql stable security definer set search_path = '' as $$
  select coalesce(json_agg(e order by e.fecha), '[]'::json) from (
    select ev.id, ev.slug, ev.nombre, ev.fecha, ev.descripcion, ev.foto_url,
      (select coalesce(json_agg(json_build_object('id', t.id, 'nombre', t.nombre, 'precio', t.precio,
          'disponibles', case when t.cupo is null then null else greatest(0, t.cupo -
            (select count(*) from beerclub.entradas x where x.tipo_id = t.id and x.estado <> 'anulada')) end)
          order by t.orden, t.precio), '[]'::json)
       from beerclub.tipos_entrada t where t.evento_id = ev.id) as tipos
    from beerclub.eventos ev
    where ev.activo and ev.fecha > now() - interval '12 hours') e;
$$;

create or replace function beerclub.eventos_staff()
returns json language plpgsql stable security definer set search_path = '' as $$
begin
  if not beerclub.es_staff() then raise exception 'Solo personal autorizado'; end if;
  return coalesce((select json_agg(e order by e.fecha) from (
    select ev.id, ev.slug, ev.nombre, ev.fecha, ev.activo, ev.foto_url,
      (select count(*) from beerclub.pedidos p where p.evento_id = ev.id and p.estado = 'pendiente') as pendientes,
      (select count(*) from beerclub.entradas x join beerclub.pedidos p on p.id = x.pedido_id
        where p.evento_id = ev.id and x.estado in ('valida','usada')) as vendidas,
      (select count(*) from beerclub.entradas x join beerclub.pedidos p on p.id = x.pedido_id
        where p.evento_id = ev.id and x.estado = 'usada') as adentro
    from beerclub.eventos ev
    where ev.activo or ev.fecha > now() - interval '2 days') e), '[]'::json);
end $$;

revoke execute on function beerclub.crear_evento(text,timestamptz,text,text,json,text), beerclub.foto_evento(int,text) from public, anon;
grant execute on function beerclub.crear_evento(text,timestamptz,text,text,json,text), beerclub.foto_evento(int,text) to authenticated;
grant execute on function beerclub.eventos_publicos() to anon, authenticated;
