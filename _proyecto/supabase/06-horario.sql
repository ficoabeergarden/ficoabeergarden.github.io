-- Horario y agenda semanal editables desde el panel (Resumen → Horario y agenda).
-- Correr una sola vez en Supabase → SQL Editor.

create table if not exists beerclub.local (
  id          int primary key default 1 check (id = 1),
  dias        jsonb not null,               -- 7 elementos, 0 = domingo … 6 = sábado
  nota        text,                         -- línea bajo la agenda
  aviso       text,                         -- aviso especial (vacío = no se muestra)
  actualizado timestamptz not null default now()
);
alter table beerclub.local enable row level security;

insert into beerclub.local (id, dias, nota) values (1, '[
  {"abierto": true,  "abre": "12:00", "cierra": "20:00", "que": "Parrilla y cerveza al mediodía", "precio": ""},
  {"abierto": false, "abre": "17:00", "cierra": "00:00", "que": "Sin servicio, volvemos el martes", "precio": ""},
  {"abierto": true,  "abre": "17:00", "cierra": "00:00", "que": "Promoción de alitas", "precio": "$0.50"},
  {"abierto": true,  "abre": "17:00", "cierra": "00:00", "que": "Masterclass de café", "precio": ""},
  {"abierto": true,  "abre": "17:00", "cierra": "00:00", "que": "Promoción de alitas", "precio": "$0.50"},
  {"abierto": true,  "abre": "17:00", "cierra": "00:00", "que": "Previa de salsa", "precio": ""},
  {"abierto": true,  "abre": "17:00", "cierra": "00:00", "que": "Presentación en vivo", "precio": ""}
]'::jsonb, 'Horario de atención 5:00pm–12:00am · Lunes cerrado')
on conflict (id) do nothing;

-- Público (la página de inicio)
create or replace function beerclub.local_publico()
returns json language sql stable security definer set search_path = '' as $$
  select json_build_object('dias', dias, 'nota', nota, 'aviso', aviso, 'actualizado', actualizado)
  from beerclub.local where id = 1;
$$;

-- Solo admin
create or replace function beerclub.guardar_local(p_dias json, p_nota text, p_aviso text)
returns void language plpgsql security definer set search_path = '' as $$
declare d json;
begin
  if not beerclub.es_staff('admin') then raise exception 'Solo admin'; end if;
  if json_array_length(coalesce(p_dias, '[]'::json)) <> 7 then raise exception 'Faltan días en el horario'; end if;
  for d in select * from json_array_elements(p_dias) loop
    if (d->>'abierto')::boolean and ((d->>'abre') !~ '^\d{2}:\d{2}$' or (d->>'cierra') !~ '^\d{2}:\d{2}$') then
      raise exception 'Revisa las horas de los días abiertos';
    end if;
    if length(coalesce(d->>'que', '')) > 80 then raise exception 'El texto de cada día debe ser corto (máx. 80 letras)'; end if;
  end loop;
  if length(coalesce(p_aviso, '')) > 140 then raise exception 'El aviso debe ser corto (máx. 140 letras)'; end if;
  update beerclub.local set dias = p_dias::jsonb,
    nota = nullif(trim(coalesce(p_nota, '')), ''),
    aviso = nullif(trim(coalesce(p_aviso, '')), ''),
    actualizado = now()
  where id = 1;
end $$;

revoke execute on function beerclub.local_publico(), beerclub.guardar_local(json, text, text) from public;
grant execute on function beerclub.local_publico() to anon, authenticated;
grant execute on function beerclub.guardar_local(json, text, text) to authenticated;
