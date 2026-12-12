-- Premios y equipo · Ficoa Beer Garden
-- Ejecutar completo en Supabase → SQL Editor (después de beerclub.sql). No borra datos.
-- La dueña (admin) crea los usuarios del personal desde el panel: usuario + clave + rol.

-- ─── Premios: la dueña los crea, edita y oculta desde el panel ───
create or replace function beerclub.guardar_recompensa(p_id int, p_nombre text, p_costo int, p_activa boolean default true)
returns void language plpgsql security definer set search_path = '' as $$
begin
  if not beerclub.es_staff('admin') then raise exception 'Solo admin'; end if;
  if length(trim(coalesce(p_nombre, ''))) < 2 then raise exception 'Escribe el nombre del premio'; end if;
  if coalesce(p_costo, 0) <= 0 then raise exception 'Los puntos deben ser mayores a 0'; end if;
  if p_id is null then
    insert into beerclub.recompensas (nombre, costo_puntos, activa, orden)
    values (trim(p_nombre), p_costo, p_activa, coalesce((select max(orden) from beerclub.recompensas), 0) + 1);
  else
    update beerclub.recompensas set nombre = trim(p_nombre), costo_puntos = p_costo, activa = p_activa where id = p_id;
  end if;
end $$;

-- ─── Equipo ───
drop function if exists beerclub.solicitar_acceso(text);

-- Crear usuario del personal. p_usuario puede ser un nombre corto ("carlos") o un email.
-- Los nombres cortos se guardan como carlos@staff.ficoabeergarden.app (no recibe correos; solo sirve para entrar).
create or replace function beerclub.crear_staff(p_nombre text, p_usuario text, p_clave text, p_rol text)
returns void language plpgsql security definer set search_path = '' as $$
declare v_id uuid := gen_random_uuid(); v_email text;
begin
  if not beerclub.es_staff('admin') then raise exception 'Solo admin'; end if;
  if length(trim(coalesce(p_nombre, ''))) < 2 then raise exception 'Escribe el nombre'; end if;
  if length(coalesce(p_clave, '')) < 6 then raise exception 'La clave debe tener al menos 6 caracteres'; end if;
  if p_rol not in ('mesero', 'admin') then raise exception 'Rol no válido'; end if;
  v_email := lower(trim(coalesce(p_usuario, '')));
  if v_email !~ '@' then
    if v_email !~ '^[a-z0-9._-]{3,30}$' then raise exception 'El usuario solo puede tener letras, números y puntos (mínimo 3)'; end if;
    v_email := v_email || '@staff.ficoabeergarden.app';
  end if;
  if exists (select 1 from auth.users where lower(email) = v_email) then raise exception 'Ese usuario ya existe'; end if;

  insert into auth.users (instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
                          raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
                          confirmation_token, recovery_token, email_change_token_new, email_change)
  values ('00000000-0000-0000-0000-000000000000', v_id, 'authenticated', 'authenticated', v_email,
          extensions.crypt(p_clave, extensions.gen_salt('bf')), now(),
          '{"provider":"email","providers":["email"]}'::jsonb, jsonb_build_object('nombre', trim(p_nombre)),
          now(), now(), '', '', '', '');
  insert into auth.identities (id, user_id, provider_id, identity_data, provider, last_sign_in_at, created_at, updated_at)
  values (gen_random_uuid(), v_id, v_id::text,
          jsonb_build_object('sub', v_id::text, 'email', v_email, 'email_verified', true), 'email', now(), now(), now());
  insert into beerclub.staff (auth_id, nombre, rol, activo) values (v_id, trim(p_nombre), p_rol, true);
end $$;

-- Cambiar la clave de alguien del equipo (si la olvidó)
create or replace function beerclub.clave_staff(p_id uuid, p_clave text)
returns void language plpgsql security definer set search_path = '' as $$
begin
  if not beerclub.es_staff('admin') then raise exception 'Solo admin'; end if;
  if length(coalesce(p_clave, '')) < 6 then raise exception 'La clave debe tener al menos 6 caracteres'; end if;
  if not exists (select 1 from beerclub.staff where auth_id = p_id) then raise exception 'No es parte del equipo'; end if;
  update auth.users set encrypted_password = extensions.crypt(p_clave, extensions.gen_salt('bf')), updated_at = now() where id = p_id;
end $$;

create or replace function beerclub.equipo()
returns json language plpgsql stable security definer set search_path = '' as $$
begin
  if not beerclub.es_staff('admin') then raise exception 'Solo admin'; end if;
  return coalesce((select json_agg(json_build_object('id', s.auth_id, 'nombre', s.nombre, 'rol', s.rol, 'activo', s.activo,
                     'usuario', replace(u.email, '@staff.ficoabeergarden.app', ''), 'yo', s.auth_id = auth.uid())
                   order by not s.activo, s.nombre)
                   from beerclub.staff s join auth.users u on u.id = s.auth_id), '[]'::json);
end $$;

-- p_accion: 'mesero' | 'admin' (activa con ese rol) | 'desactivar'
create or replace function beerclub.gestionar_staff(p_id uuid, p_accion text)
returns void language plpgsql security definer set search_path = '' as $$
begin
  if not beerclub.es_staff('admin') then raise exception 'Solo admin'; end if;
  if p_id = auth.uid() then raise exception 'No puedes cambiar tu propio acceso'; end if;
  if p_accion in ('mesero', 'admin') then
    update beerclub.staff set rol = p_accion, activo = true where auth_id = p_id;
  elsif p_accion = 'desactivar' then
    update beerclub.staff set activo = false where auth_id = p_id;
  else
    raise exception 'Acción no válida';
  end if;
end $$;

revoke execute on function beerclub.guardar_recompensa(int,text,int,boolean), beerclub.crear_staff(text,text,text,text),
                           beerclub.clave_staff(uuid,text), beerclub.equipo(), beerclub.gestionar_staff(uuid,text) from public, anon;
grant execute on function beerclub.guardar_recompensa(int,text,int,boolean), beerclub.crear_staff(text,text,text,text),
                          beerclub.clave_staff(uuid,text), beerclub.equipo(), beerclub.gestionar_staff(uuid,text) to authenticated;
