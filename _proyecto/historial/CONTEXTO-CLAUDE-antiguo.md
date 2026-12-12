# CONTEXTO-CLAUDE · Ficoa Beer Garden
## 1. Qué es
Sitio móvil para Ficoa Beer Garden (bar/restaurante en Av. los Guaytambos y Albaricoques, Ficoa, Ambato, Ecuador). Páginas estáticas (HTML/CSS/JS sin build) publicadas en GitHub Pages: `ficoabeergarden.github.io`. Incluye landing, carta, pedidos a domicilio por WhatsApp (098 455 1000) y un programa de fidelización "Beer Club" con puntos y QR sobre Supabase.
## 2. Mapa del proyecto
- `Beer Garden · Landing v2.dc.html`, `Beer Garden · Carta.dc.html`, `Beer Garden · Domicilio.dc.html`: fuentes editables (Design Components) de las 3 páginas públicas. Se exportan como HTML autocontenido a `beergarden/`.
- `support.js`: runtime de los Design Components (no editar).
- `beergarden/`: carpeta publicable (repo GitHub Pages).
  - `index.html`: landing exportada (autocontenida, imágenes embebidas). Enlaza a carta, domicilio y Beer Club.
  - `carta.html`: carta completa exportada.
  - `domicilio.html`: pedido a domicilio exportado.
  - `club.html`: tarjeta del cliente Beer Club (HTML/JS a mano, ~31 KB).
  - `staff.html`: panel del personal (HTML/JS a mano, ~18 KB, noindex).
  - `README.md`: instrucciones de publicación y pendientes.
  - `bgc/tex-madera.jpg`, `bgc/tex-cesped.jpg`: texturas de botones.
  - `supabase/beerclub.sql`: respaldo completo de la base de datos.
- `bgc/`: imágenes optimizadas (jpg) usadas por las fuentes DC: logo, alitas, ambiente, lounge, sabores, flyers de eventos (ev-*), texturas.
- `bg/`: imágenes originales (png) y `menu.pdf` (carta original).
- `_ds/`: design system Nocturne (tokens base, adaptados).
- `uploads/`: capturas de referencia y `efectos-cup33.css` + `ejemplo.html` (efectos CSS de origen que se adaptaron).
## 3. Decisiones tomadas
- Paleta propia sobre Nocturne: crema, tinta, verde, ámbar. Efectos CSS adaptados de cup33: zigzag (`fx-zig`), píldoras deslizantes, sello girado (`fx-badge`), arco (`fx-arc`), botones con textura madera/césped (`fx-press`).
- Páginas públicas autocontenidas: no necesitan servidor; se enlazan entre sí en la misma carpeta.
- Domicilio no cobra en línea: arma el pedido y abre WhatsApp con platos, total, dirección y forma de pago. Envío y tiempo se confirman por chat.
- Beer Club sin SMS ni proveedores externos: el cliente se registra con celular + PIN de 4 dígitos; su token queda en el navegador (`localStorage.bc_token`) y se guarda mandándose el enlace `club.html#t=<token>` por WhatsApp.
- Personal entra con email/clave de Supabase Auth y debe existir en `beerclub.staff`.
- Puntos: 10 pts por cada $1. Multiplicador por nivel según puntos acumulados (compra+bono): Espuma <500 ×1, Lúpulo ≥500 ×1.25, Barril ≥1500 ×1.5.
- Bonos: 50 pts de bienvenida; 100 pts al que refiere (código amigo = 6 primeros caracteres del token).
- Anti-abuso: una compra por cliente cada 10 min; monto 0–1000; 5 PIN fallidos = bloqueo 15 min; código de canje de 6 dígitos válido 5 min.
- Todo en schema `beerclub` separado (no toca `public`). Clientes no leen tablas: solo funciones con su token. Toda escritura pasa por funciones SECURITY DEFINER; no hay políticas de insert/update/delete.
- Aviso "+X pts" en vivo sin Realtime: club.html consulta `mi_tarjeta` cada pocos segundos mientras está abierta.
- Recompensas iniciales: Jarra de barril 150, 10 alitas 250, Picada para 2 600.
## 4. Estado actual
- Landing, carta y domicilio publicadas. Landing tiene botón a Beer Club.
- club.html: registro, entrar, tarjeta con QR, puntos, nivel, ruta visual de premios e historial; canje con código y cuenta regresiva.
- staff.html: login + 3 pestañas (Panel, Sumar, Canjear) como botones grandes con descripción. Lista para que Priscila entre con su email y clave.
- Supabase: proyecto `jukpaqtriemqvxormrgb.supabase.co`, schema `beerclub` (hay que exponerlo en Settings → API → Exposed schemas).
- Pendiente: probar flujo completo (registro → escaneo → aviso en vivo). Definir costo de envío y zonas, actualizar flyers de agenda semanalmente, premio del juego "Atrapa la espuma" (50 de 56 gotas). Opcional: cartel imprimible con QR para mesas.
- Alta de personal: Authentication → Users → Add user, luego `insert into beerclub.staff (auth_id, nombre, rol) values ('<uuid>', 'Nombre', 'admin');`
## 5. Pantallas
### index.html (Landing) · sin base de datos
Hero con CTA a la carta; accesos rápidos (Carta, Reservar, Eventos, Cómo llegar, Pedir a domicilio); destacados de carta; agenda de eventos (flyers); reservas por WhatsApp; juego "Atrapa la espuma" (30 s); ubicación y horario; botón a Beer Club.
### carta.html (Carta) · sin base de datos
Carta completa por categorías con píldoras de navegación; botón de reserva por WhatsApp; volver al inicio; horario y dirección.
### domicilio.html (Pedido a domicilio) · sin base de datos
Platos con +/– (alitas y costillitas, hamburguesas, pizzas, sánduches, entradas, litro de cerveza, gaseosa); nombre, dirección, referencia, forma de pago; botón que abre WhatsApp al 098 455 1000 con el pedido redactado y el total.
### club.html (Beer Club · cliente) · Supabase anon, schema beerclub
Librerías: supabase-js v2, qrcode-generator. Vistas:
- Intro (`viewIntro`): beneficios y ruta de premios animada → lee tabla `recompensas`.
- Registro (`viewRegistro`): nombre, celular, PIN, fecha nac., código amigo, acepta WhatsApp → `rpc registrar_cliente` → guarda token.
- Bienvenida (`viewBienvenida`): +50 pts, botón para mandarse el enlace por WhatsApp.
- Entrar (`viewEntrar`): celular + PIN → `rpc entrar`.
- Tarjeta (`viewTarjeta`/`paintTarjeta`): QR (qr_token), puntos, nivel y multiplicador, ruta de premios, código amigo, historial → `rpc mi_tarjeta` con sondeo periódico (`startPoll`), aviso toast al subir puntos.
- Canje (`pedirCanje`/`paintCanje`): elige recompensa → `rpc solicitar_canje` → muestra código de 6 dígitos con cuenta regresiva de 5 min.
### staff.html (Beer Club · personal) · Supabase authenticated, schema beerclub
Librerías: supabase-js v2 (sesión persistente), html5-qrcode.
- Login (`viewLogin`): email/clave Supabase Auth; verifica fila en tabla `staff`.
- Panel (`viewPanel`): socios, activos 30 días, visitas del mes, ticket promedio, canjes del mes, clientes dormidos con enlace WhatsApp → `rpc panel_resumen` (solo admin); lee `clientes`, `saldos`, `movimientos`.
- Sumar (`viewScan` → `viewMonto`): escanea QR con cámara o busca cliente por celular (`buscar`, tabla `clientes`/`saldos`), ingresa monto y ticket → `rpc sumar_puntos`.
- Canjear (`viewCanjear`): ingresa el código de 6 dígitos del cliente → `rpc confirmar_canje`.
- `ajustar_puntos` existe en la base (admin) pero no tiene pantalla todavía.
## 6. Base de datos (supabase/beerclub.sql, sin comentarios)
Tablas: clientes, staff, movimientos, recompensas, canjes. Vista: saldos. Funciones: es_staff, registrar_cliente, entrar, mi_tarjeta, sumar_puntos, solicitar_canje, confirmar_canje, ajustar_puntos, panel_resumen.
```sql
create schema if not exists beerclub;
create table if not exists beerclub.clientes (
  id              uuid primary key default gen_random_uuid(),
  telefono        text unique not null,
  pin_hash        text not null,
  intentos        int not null default 0,
  bloqueado_hasta timestamptz,
  nombre          text not null,
  fecha_nac       date,
  qr_token        text unique not null default replace(gen_random_uuid()::text,'-',''),
  referido_por    uuid references beerclub.clientes(id),
  acepta_whatsapp boolean not null default true,
  creado_en       timestamptz not null default now()
);
create table if not exists beerclub.staff (
  auth_id   uuid primary key references auth.users(id) on delete cascade,
  nombre    text not null,
  rol       text not null check (rol in ('mesero','admin')),
  activo    boolean not null default true
);
create table if not exists beerclub.movimientos (
  id           bigint generated always as identity primary key,
  cliente_id   uuid not null references beerclub.clientes(id),
  staff_id     uuid references beerclub.staff(auth_id),
  tipo         text not null check (tipo in ('compra','canje','bono','ajuste','vencimiento')),
  monto_compra numeric(10,2),
  puntos       integer not null,
  ref_ticket   text unique,
  nota         text,
  creado_en    timestamptz not null default now()
);
create index if not exists movimientos_cliente_idx on beerclub.movimientos (cliente_id, creado_en desc);
create table if not exists beerclub.recompensas (
  id            int generated always as identity primary key,
  nombre        text not null,
  costo_puntos  integer not null check (costo_puntos > 0),
  activa        boolean not null default true,
  orden         int not null default 0
);
create table if not exists beerclub.canjes (
  id             bigint generated always as identity primary key,
  cliente_id     uuid not null references beerclub.clientes(id),
  recompensa_id  int not null references beerclub.recompensas(id),
  codigo         text not null,
  expira_en      timestamptz not null,
  usado_en       timestamptz,
  staff_id       uuid references beerclub.staff(auth_id),
  creado_en      timestamptz not null default now()
);
create index if not exists canjes_codigo_idx on beerclub.canjes (codigo) where usado_en is null;
create or replace view beerclub.saldos with (security_invoker = true) as
select c.id as cliente_id,
       coalesce(sum(m.puntos),0)::int as puntos,
       coalesce(sum(m.puntos) filter (where m.tipo in ('compra','bono')),0)::int as acumulado,
       case
         when coalesce(sum(m.puntos) filter (where m.tipo in ('compra','bono')),0) >= 1500 then 'barril'
         when coalesce(sum(m.puntos) filter (where m.tipo in ('compra','bono')),0) >= 500  then 'lupulo'
         else 'espuma'
       end as nivel,
       max(m.creado_en) filter (where m.tipo = 'compra') as ultima_visita
from beerclub.clientes c
left join beerclub.movimientos m on m.cliente_id = c.id
group by c.id;
alter table beerclub.clientes    enable row level security;
alter table beerclub.staff       enable row level security;
alter table beerclub.movimientos enable row level security;
alter table beerclub.recompensas enable row level security;
alter table beerclub.canjes      enable row level security;
create or replace function beerclub.es_staff(p_rol text default null)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (select 1 from beerclub.staff s
                 where s.auth_id = auth.uid() and s.activo
                   and (p_rol is null or s.rol = p_rol or s.rol = 'admin'));
$$;
drop policy if exists "staff ve clientes" on beerclub.clientes;
create policy "staff ve clientes" on beerclub.clientes for select to authenticated
  using (beerclub.es_staff());
drop policy if exists "staff ve movimientos" on beerclub.movimientos;
create policy "staff ve movimientos" on beerclub.movimientos for select to authenticated
  using (beerclub.es_staff());
drop policy if exists "recompensas visibles" on beerclub.recompensas;
create policy "recompensas visibles" on beerclub.recompensas for select to anon, authenticated
  using (activa or beerclub.es_staff('admin'));
drop policy if exists "staff ve canjes" on beerclub.canjes;
create policy "staff ve canjes" on beerclub.canjes for select to authenticated
  using (beerclub.es_staff());
drop policy if exists "staff se ve" on beerclub.staff;
create policy "staff se ve" on beerclub.staff for select to authenticated
  using (auth_id = auth.uid() or beerclub.es_staff('admin'));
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
  insert into beerclub.movimientos (cliente_id, tipo, puntos, nota) values (v_id, 'bono', 50, 'Bienvenida');
  if v_ref is not null then
    insert into beerclub.movimientos (cliente_id, tipo, puntos, nota) values (v_ref, 'bono', 100, 'Amigo referido');
  end if;
  return v_token;
end $$;
create or replace function beerclub.entrar(p_telefono text, p_pin text)
returns text language plpgsql security definer set search_path = '' as $$
declare c beerclub.clientes;
begin
  select * into c from beerclub.clientes where telefono = regexp_replace(p_telefono, '\D', '', 'g');
  if c.id is null then raise exception 'Celular o PIN incorrecto'; end if;
  if c.bloqueado_hasta > now() then raise exception 'Demasiados intentos. Prueba en 15 minutos'; end if;
  if c.pin_hash <> extensions.crypt(p_pin, c.pin_hash) then
    update beerclub.clientes set
      bloqueado_hasta = case when intentos + 1 >= 5 then now() + interval '15 minutes' end,
      intentos = case when intentos + 1 >= 5 then 0 else intentos + 1 end
    where id = c.id;
    raise exception 'Celular o PIN incorrecto';
  end if;
  update beerclub.clientes set intentos = 0, bloqueado_hasta = null where id = c.id;
  return c.qr_token;
end $$;
create or replace function beerclub.mi_tarjeta(p_token text)
returns json language sql stable security definer set search_path = '' as $$
  select json_build_object(
    'nombre', c.nombre, 'qr', c.qr_token, 'codigo_amigo', upper(left(c.qr_token,6)),
    'puntos', s.puntos, 'acumulado', s.acumulado, 'nivel', s.nivel,
    'historial', coalesce((select json_agg(h) from (
        select tipo, puntos, nota, creado_en from beerclub.movimientos
        where cliente_id = c.id order by creado_en desc limit 20) h), '[]'::json))
  from beerclub.clientes c join beerclub.saldos s on s.cliente_id = c.id
  where c.qr_token = p_token;
$$;
create or replace function beerclub.sumar_puntos(p_qr text, p_monto numeric, p_ticket text default null)
returns json language plpgsql security definer set search_path = '' as $$
declare v_cli uuid; v_nivel text; v_mult numeric; v_pts int; v_saldo int;
begin
  if not beerclub.es_staff('mesero') then raise exception 'Solo personal autorizado'; end if;
  if p_monto <= 0 or p_monto > 1000 then raise exception 'Monto fuera de rango'; end if;
  select id into v_cli from beerclub.clientes where qr_token = p_qr;
  if v_cli is null then raise exception 'QR no válido'; end if;
  if exists (select 1 from beerclub.movimientos where cliente_id = v_cli and tipo = 'compra'
             and creado_en > now() - interval '10 minutes') then
    raise exception 'Este cliente ya sumó puntos hace menos de 10 minutos';
  end if;
  select nivel into v_nivel from beerclub.saldos where cliente_id = v_cli;
  v_mult := case v_nivel when 'barril' then 1.5 when 'lupulo' then 1.25 else 1 end;
  v_pts  := floor(p_monto * 10 * v_mult);
  insert into beerclub.movimientos (cliente_id, staff_id, tipo, monto_compra, puntos, ref_ticket)
  values (v_cli, auth.uid(), 'compra', p_monto, v_pts, p_ticket);
  select puntos, nivel into v_saldo, v_nivel from beerclub.saldos where cliente_id = v_cli;
  return json_build_object('puntos_sumados', v_pts, 'saldo', v_saldo, 'nivel', v_nivel,
                           'cliente', (select nombre from beerclub.clientes where id = v_cli));
end $$;
create or replace function beerclub.solicitar_canje(p_token text, p_recompensa int)
returns json language plpgsql security definer set search_path = '' as $$
declare v_cli uuid; v_costo int; v_saldo int; v_cod text; v_exp timestamptz;
begin
  select id into v_cli from beerclub.clientes where qr_token = p_token;
  if v_cli is null then raise exception 'No registrado'; end if;
  select costo_puntos into v_costo from beerclub.recompensas where id = p_recompensa and activa;
  if v_costo is null then raise exception 'Recompensa no disponible'; end if;
  select puntos into v_saldo from beerclub.saldos where cliente_id = v_cli;
  if v_saldo < v_costo then raise exception 'Puntos insuficientes'; end if;
  update beerclub.canjes set expira_en = now() where cliente_id = v_cli and usado_en is null and expira_en > now();
  v_cod := lpad((floor(random()*1000000))::int::text, 6, '0');
  v_exp := now() + interval '5 minutes';
  insert into beerclub.canjes (cliente_id, recompensa_id, codigo, expira_en) values (v_cli, p_recompensa, v_cod, v_exp);
  return json_build_object('codigo', v_cod, 'expira_en', v_exp);
end $$;
create or replace function beerclub.confirmar_canje(p_codigo text)
returns json language plpgsql security definer set search_path = '' as $$
declare v beerclub.canjes; v_costo int; v_nombre text;
begin
  if not beerclub.es_staff('mesero') then raise exception 'Solo personal autorizado'; end if;
  select * into v from beerclub.canjes where codigo = p_codigo and usado_en is null and expira_en > now()
    order by creado_en desc limit 1 for update;
  if v.id is null then raise exception 'Código inválido o vencido'; end if;
  select costo_puntos, nombre into v_costo, v_nombre from beerclub.recompensas where id = v.recompensa_id;
  if (select puntos from beerclub.saldos where cliente_id = v.cliente_id) < v_costo then
    raise exception 'Puntos insuficientes';
  end if;
  update beerclub.canjes set usado_en = now(), staff_id = auth.uid() where id = v.id;
  insert into beerclub.movimientos (cliente_id, staff_id, tipo, puntos, nota)
  values (v.cliente_id, auth.uid(), 'canje', -v_costo, v_nombre);
  return json_build_object('recompensa', v_nombre,
                           'cliente', (select nombre from beerclub.clientes where id = v.cliente_id));
end $$;
create or replace function beerclub.ajustar_puntos(p_cliente uuid, p_puntos int, p_nota text)
returns void language plpgsql security definer set search_path = '' as $$
begin
  if not beerclub.es_staff('admin') then raise exception 'Solo admin'; end if;
  insert into beerclub.movimientos (cliente_id, staff_id, tipo, puntos, nota)
  values (p_cliente, auth.uid(), 'ajuste', p_puntos, p_nota);
end $$;
create or replace function beerclub.panel_resumen()
returns json language plpgsql stable security definer set search_path = '' as $$
begin
  if not beerclub.es_staff('admin') then raise exception 'Solo admin'; end if;
  return json_build_object(
    'socios',        (select count(*) from beerclub.clientes),
    'activos_30d',   (select count(*) from beerclub.saldos where ultima_visita > now() - interval '30 days'),
    'visitas_mes',   (select count(*) from beerclub.movimientos where tipo='compra' and creado_en > date_trunc('month', now())),
    'ticket_prom',   (select round(avg(monto_compra),2) from beerclub.movimientos where tipo='compra' and creado_en > now() - interval '30 days'),
    'canjes_mes',    (select count(*) from beerclub.canjes where usado_en > date_trunc('month', now())),
    'dormidos',      coalesce((select json_agg(d) from (
                        select c.nombre, c.telefono, s.ultima_visita, s.puntos,
                               'https://wa.me/' || c.telefono || '?text=' ||
                               replace('Hola ' || c.nombre || ', te extrañamos en Ficoa Beer Garden. Tienes ' || s.puntos || ' pts esperándote 🍺', ' ', '%20') as whatsapp
                        from beerclub.clientes c join beerclub.saldos s on s.cliente_id = c.id
                        where c.acepta_whatsapp and s.ultima_visita < now() - interval '30 days'
                        order by s.ultima_visita limit 50) d), '[]'::json)
  );
end $$;
grant usage on schema beerclub to anon, authenticated;
grant select on all tables in schema beerclub to authenticated;
grant select on beerclub.recompensas to anon;
revoke execute on all functions in schema beerclub from public, anon;
grant execute on all functions in schema beerclub to authenticated;
grant execute on function beerclub.es_staff(text),
                          beerclub.registrar_cliente(text,text,text,date,boolean,text),
                          beerclub.entrar(text,text),
                          beerclub.mi_tarjeta(text),
                          beerclub.solicitar_canje(text,int) to anon;
insert into beerclub.recompensas (nombre, costo_puntos, orden)
select * from (values ('Jarra de barril', 150, 1), ('10 alitas', 250, 2), ('Picada para 2', 600, 3)) v(n,c,o)
where not exists (select 1 from beerclub.recompensas);
```
