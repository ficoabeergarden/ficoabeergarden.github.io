# Ficoa Beer Garden · Contexto completo para Claude Code

Léelo entero antes de tocar cualquier archivo. Esta es la fuente de verdad del proyecto (actualizado 12 dic 2026).

## 1. Qué es y para quién trabajas
- **Negocio:** Ficoa Beer Garden, bar-restaurante con terraza/jardín. Av. los Guaytambos y Albaricoques, Ficoa, Ambato, Ecuador. Abre todos los días desde las 5 pm. WhatsApp 098 455 1000 (`593984551000`). Instagram @ficoabeergarden.
- **Quién mantiene el sitio:** 33r (agencia). Pie "powered by 33r" en todas las páginas, enlace `https://33rec.github.io/?utm_source=ficoa-beer-garden&utm_medium=powered_by&utm_campaign=credit`.
- **Quién te escribe:** no es programador. Responde en español simple, pasos cortos, sin jerga. Antes de cambios grandes explica qué vas a hacer y pide confirmación. Después de cada cambio di exactamente qué archivos tocaste.
- **Sitio en vivo:** GitHub Pages → `https://ficoabeergarden.github.io/` (rama `main`, raíz del repo). Publicar = commit + push a `main`; tarda 1–2 min. **Mientras el usuario no diga "publica", todo se sube solo a la rama de trabajo (ej. `claude/...`), nunca a `main`.**
- **Stack:** HTML/CSS/JS estático. **Sin build, sin npm, sin framework, sin bundler.** No agregues ninguno.
- **Base de datos:** Supabase, proyecto `jukpaqtriemqvxormrgb` (`https://jukpaqtriemqvxormrgb.supabase.co`), todo en el schema `beerclub` (expuesto en Settings → API → Exposed schemas). La clave `anon` ya está dentro de los HTML; es pública por diseño.

## 2. Reglas que no se rompen
1. **Los archivos de la raíz SON producción.** Lo que hay en el repo es lo que ve la gente.
2. **Cada cambio en un archivo público → subir la versión de caché en `sw.js`** (hoy `"bg-v8"`; el siguiente cambio la pasa a `"bg-v9"` → …). Si no, los celulares siguen mostrando lo viejo.
3. **Nunca volver a correr los `.sql` de `_proyecto/supabase/`.** Ya están aplicados en la base en vivo; son respaldo/documentación. Algunos reemplazan funciones de otros (ver §6). Para cambiar la base: crear `_proyecto/supabase/12-nombre.sql` (luego 13, 14…), que sea idempotente (`create or replace`, `if not exists`), que no borre datos, y explicar paso a paso: Supabase → SQL Editor → pegar → Run.
4. **Nunca** escribir la clave `service_role` ni contraseñas en el código.
5. **No romper datos de clientes:** puntos, entradas, pedidos y socios están en vivo. Nada de `drop table`, `delete` ni `truncate` sin que el usuario lo pida explícitamente.
6. Mantener: pie "powered by 33r", textos en español de Ecuador tuteando, botones de 44 px mínimo (todo es móvil).
7. `_proyecto/` es referencia interna (no la usa el sitio). `_proyecto/negocio/` (propuesta comercial con precios) NO va al repo: está en `.gitignore`. Si el usuario necesita que leas algo de ahí, que te lo pegue en el chat.
8. Probar en local antes de publicar cambios grandes: `python3 -m http.server 8000` → `http://localhost:8000`. Agregar `?xm=0` para ver sin Navidad, `?hw=1` para ver Halloween.

## 3. Archivos
```
/ (raíz = sitio publicado)
├─ index.html          Inicio (BUNDLE, ver §4)
├─ carta.html          Carta (BUNDLE)
├─ domicilio.html      Pedido a domicilio (BUNDLE)
├─ agenda.html         Eventos + entradas (HTML a mano)
├─ club.html           Beer Club cliente (HTML a mano)
├─ staff.html          Panel dueña/equipo, instalable como app (HTML a mano)
├─ staff.webmanifest   Manifest de la app "BG Staff"
├─ club.webmanifest    Manifest de la app "Ficoa Beer Garden Club" (nombre corto "Ficoa Club")
├─ navidad.js          Tema navideño automático
├─ sw.js               Service Worker (caché offline)
├─ bgc/                Imágenes
│   ├─ alitas, ambiente, lounge, sabores, ev-beder, ev-monster, ev-rock, ev-verano .webp
│   ├─ tex-cesped.jpg, tex-madera.jpg   texturas de botones (agenda y club); única excepción .jpg
│   ├─ plato-*.webp    6 fotos reales (terraza, brindis, pizza, alitas, jarros, coctel) de la sección "Tu noche en Ficoa" del Inicio
│   ├─ xm-*.webp       8 fotos navideñas (las usa el Inicio en diciembre). `xm-gorro.webp` = gorrito de Papá Noel con fondo transparente (lo usa navidad.js en todas las páginas)
│   ├─ staff-180/192/512/512-mask.png   íconos de la app de staff
│   └─ club-180/192/512/512-mask.png    íconos de la app del Club: el **logo original** de madera redibujado en alta calidad con IA (protagonista), **sin texto extra** (nada de "CLUB"), rodeado por una corona completa de laureles dorados con lúpulo verde abajo y en los lados, sobre fondo oscuro con brillo ámbar. **Diseño aprobado por la dueña.** Descartados: cinta roja (vulgar), estilo sticker "juvenil" (se ve hecho por IA) y la placa "CLUB" (le quitaba limpieza). No volver a ninguno
├─ CLAUDE.md           este archivo
└─ _proyecto/          referencia interna (el sitio no la usa)
    ├─ supabase/01…11-*.sql    historial de la base, en orden
    ├─ supabase/viejos/        beerclub.sql y eventos.sql ANTIGUOS (escala de puntos obsoleta). NO correr jamás
    ├─ negocio/                NO está en el repo: propuesta 33r, menú original, guion de prueba del panel
    ├─ fuentes-diseno/         fuentes de los bundles (formato del editor anterior, ver §4)
    ├─ historial/CONTEXTO-CLAUDE-antiguo.md   contexto viejo, DESACTUALIZADO en puntos y pestañas
    └─ originales/logo.png, icono-club-1024.png   logo original (170 px) y fuente del ícono del Club
```

## 4. Cómo editar cada tipo de página (IMPORTANTE)

### 4a. agenda.html, club.html, staff.html → HTML normal
Escritos a mano. CSS en `<style>`, JS en `<script>` al final. Se editan normal.
Librerías por CDN: `@supabase/supabase-js@2`, `qrcode-generator@1.4.4` (agenda, club), `html5-qrcode@2.3.8` (staff). Fuentes Google: Space Mono + DM Mono.

### 4b. index.html, carta.html, domicilio.html → BUNDLES (cuidado)
Fueron exportados desde un editor de diseño como páginas autocontenidas ("Bundled Page"). Estructura:
- `<script type="__bundler/manifest">`: recursos embebidos (imágenes, fuentes, runtime) en base64. **No tocar.**
- `<script type="__bundler/template">`: **todo el contenido visible** (HTML + estilos inline + lógica JS) guardado como **un string JSON**. Ahí se editan textos, precios y enlaces.

Reglas para editar dentro del template:
- Las comillas van escapadas `\"`, los saltos de línea son `\n`, y `</` se escribe `<\u002F`. Mantén ese formato exacto o la página queda en blanco.
- Busca el texto exacto (ej. `Pizza estilo Chicago`) y reemplaza solo lo necesario.
- Después de editar, valida que el JSON siga siendo válido: extrae el contenido del script y haz `JSON.parse`. Si falla, revierte.
- Abre la página en local y confirma que carga.
- Los estilos son inline (`style=\"...\"`), no hay clases CSS globales salvo `<helmet><style>` dentro del template.
- `_proyecto/fuentes-diseno/*.dc.html` son las fuentes originales, **pero pueden estar desactualizadas** respecto a los bundles (la carta de 97 productos, Navidad y "powered by 33r" se aplicaron sobre los bundles). La verdad es el bundle de la raíz.
- Si piden un cambio grande en estas 3 páginas, propone primero convertir esa página a HTML normal (como agenda.html) extrayendo el template; no lo hagas sin permiso.

### Datos de la carta (carta.html)
Arreglo JS dentro del template: `{ id: "pizzas", titulo: "Pizzas", nota: "", items: [ { n: "Nombre", p: "$15,00", d: "Descripción" }, … ] }`.
- Precios como texto con coma decimal: `"$15,00"`.
- 97 productos del menú oficial. Categorías: Cervezas artesanales, Cócteles clásicos, Cócteles de la casa, Shots, Vinos, Botellas, Picadas, Platos fuertes, Sánduches, Alitas, Hamburguesas, Pizzas, Pastas, Bebidas sin alcohol.
- Nombres de categorías acordados: "Cocteles" (no "Tragos"), "Botellas" (no "Licores").
- Cervezas artesanales con nombres de mitología griega (Zeus, Medusa, Minotauro, Afrodita, Ceres…), más Black Garden, Honey Moon, Engañosa IPA, Golden Trigo, etc.
- Barra de categorías fija (sticky) al bajar. Mantener.
- Botón de reserva → WhatsApp `593984551000`.

### domicilio.html
Arma un carrito con +/– por plato y abre WhatsApp `593984551000` con el pedido redactado, total, dirección y forma de pago. **No cobra en línea.** Envío y tiempo se confirman por chat. Constante `TEL` en la lógica. Barra de categorías fija.

### index.html (Inicio)
Hero, accesos rápidos (Carta, Reservar, Eventos, Cómo llegar, Domicilio, Beer Club), destacados, sección "Tu noche en Ficoa" (`#noche`: mosaico compacto de 6 fotos con título y precio encima, sin párrafos; si cambia un precio en carta.html, cámbialo también aquí), agenda (rpc `eventos_publicos`), horario editable (rpc `local_publico`, caché en `localStorage.bg_local`), juego "Atrapa la espuma" (30 s, récord en `localStorage.bg_espuma`), ubicación (Google Maps), Instagram.

## 5. Temas de temporada (automáticos)
- **Halloween:** 25 sep – 1 nov. Script al inicio de cada página pone la clase `hw` en `<html>`. Forzar `?hw=1`, apagar `?hw=0`. Estilos `hw-*` y fotos `hw-img` dentro de cada página.
- **Navidad:** 1 dic – 6 ene, en `navidad.js` (cargado con `defer` en index, carta, domicilio, agenda, club; **no** en staff). Pone la clase `xm` en `<html>`. Forzar `?xm=1`, apagar `?xm=0`. No se activa si `hw` está activo.
  - Barra superior con luces titilantes (68 px, `body` recibe `padding-top:68px`), guirnaldas extra en Inicio, nieve cayendo, fotos `bgc/xm-*.webp` en Inicio.
  - Botones `.btn`: rojos con costura blanca y **montoncitos de nieve** en las esquinas (`::before`, SVG inline en data URI).
  - **Gorritos de Papá Noel** en `h1` (`::before`) y en tarjetas `.box` / `.fx-lift` (`::after`), excepto `.fx-ticket`. Usan la imagen `bgc/xm-gorro.webp` (foto 3D hecha con IA, 260 px, ya inclinada; ya no se gira por CSS). En `h1` se apoya sobre la primera letra (`top:-.22em; left:-.16em`); si el título cambia de tamaño, revisar que no tape la etiqueta pequeña de arriba.
  - Respeta `prefers-reduced-motion`.
  - Ojo: los `::before/::after` de `.btn`, `h1`, `.box` están ocupados en modo `xm`; si agregas pseudo-elementos ahí, revisa que no choquen.
- Tarjetas de jarro sin bordes (decisión de diseño para Halloween). No volver a ponerles borde.

## 6. Base de datos (Supabase, schema `beerclub`)
Orden en que se aplicaron (todo ya corrido):
| Archivo | Qué hace |
|---|---|
| 01-beerclub.sql | Tablas clientes, staff, movimientos, recompensas, canjes; vista saldos; RLS; funciones base. **Su escala de puntos (10 pts/$ con niveles) está OBSOLETA.** |
| 02-puntos-nuevos.sql | Escala intermedia 2 pts/$10. **OBSOLETA**, reemplazada por 11. |
| 03-eventos.sql | Tablas eventos, tipos_entrada, pedidos, entradas; compra, confirmación de pago, QR, puerta. |
| 04-eventos-foto.sql | Bucket público "eventos" en Storage; solo admin sube fotos. |
| 05-eventos-etapas.sql | Etapas de precio (preventa → general por cupo/fecha) y venta en puerta. |
| 06-horario.sql | Tabla `local`: horario y agenda semanal editables desde el panel. |
| 07-comprobantes.sql | Cliente sube foto del comprobante de transferencia; staff lo ve en Pagos. |
| 08-cedula.sql | Cédula en la compra de entradas. |
| 09-premios-equipo.sql | Admin crea/edita premios y usuarios del equipo desde el panel. |
| 10-actividad-equipo.sql | Conteo de acciones por persona del equipo. |
| 11-puntos-1x1.sql | **Escala VIGENTE** de puntos (ver §7). |

Si una función aparece en varios archivos, **vale la versión del archivo con número más alto.**

Principios de seguridad:
- RLS activado en todas las tablas. Clientes (rol `anon`) **no leen tablas**: todo pasa por funciones `SECURITY DEFINER` que reciben su token.
- Staff usa Supabase Auth (rol `authenticated`) y debe tener fila activa en `beerclub.staff` (`rol` = `mesero` o `admin`; en la interfaz "Staff" = mesero). `beerclub.es_staff(p_rol)` valida permisos; admin pasa todo.
- Toda escritura pasa por funciones; no hay políticas de insert/update/delete.
- Funciones nuevas: `security definer set search_path = ''`, nombres con schema completo (`beerclub.tabla`), validar permisos al inicio, y `grant execute` al rol correcto (anon solo si es para clientes).

RPC por página:
- **index:** eventos_publicos, local_publico (vía fetch REST).
- **agenda:** eventos_publicos, comprar_entradas, mi_pedido, mis_entradas, mi_tarjeta, mi_comprobante, enviar_comprobante, ver_entrada.
- **club:** registrar_cliente, entrar, mi_tarjeta, solicitar_canje, mis_entradas, eventos_publicos.
- **staff:** eventos_staff, sumar_puntos, confirmar_canje, guardar_recompensa, panel_resumen, comprobantes_uso, marcar_comprobantes_borrados, local_publico, guardar_local, actividad_equipo, equipo, crear_staff, clave_staff, gestionar_staff, tipos_staff, foto_evento, pedidos_evento, confirmar_pago, anular_pedido, reemitir_entrada, activar_evento, lista_puerta, validar_entrada, venta_puerta, crear_evento.
- Existe `ajustar_puntos` (admin) sin pantalla.

localStorage usado (no renombrar, los clientes ya lo tienen guardado):
- `bc_token` (token del cliente del Club, agenda + club), `bc_pedidos`, `bc_c_*` (agenda), `bc_yo`, `bc_pago` (staff), `bg_local`, `bg_espuma` (index), `bg_staff_inst_x` (aviso de instalar app de staff), `bc_inst_x` (aviso de agregar el Club a inicio).

## 7. Beer Club (reglas vigentes)
- **1 punto por cada $1** de consumo, redondeado hacia abajo ($15,50 = 15 pts). Sin niveles ni multiplicador.
- **Bienvenida: 10 pts. Invitar a un amigo: 2 pts** (código amigo = 6 primeros caracteres del token).
- Confirmar pago de entradas o venta en puerta también suma puntos si el comprador es socio.
- Cliente se registra con celular + PIN de 4 dígitos (sin SMS). Su token queda en `localStorage.bc_token`; puede guardarlo mandándose `club.html#t=<token>` por WhatsApp.
- Tarjeta con QR; staff lo escanea y escribe el monto → `sumar_puntos`.
- Canje: cliente elige premio → código de 6 dígitos válido 5 min → staff lo confirma en el panel.
- Anti-abuso: 1 compra por cliente cada 10 min; monto entre 0 y 1000; 5 PIN fallidos = bloqueo 15 min.
- Aviso "+X pts" en vivo: club.html consulta `mi_tarjeta` cada pocos segundos (no usa Realtime).
- Premios: los crea/edita/oculta la dueña desde el panel (Premios).
- **Agregar a pantalla de inicio:** `club.html` es instalable (`club.webmanifest` + íconos `bgc/club-*.png` + `apple-touch-icon`). Un aviso inferior "Lleva el Club en tu inicio" sale **solo cuando la persona ya es socia** (tarjeta abierta), nunca en la pantalla de registro. Android: botón "Agregar a inicio" (`beforeinstallprompt`); iPhone: explica Compartir → Agregar a inicio. "Ahora no" lo oculta 3 días; si ya está instalada (modo standalone) no sale. Código: script al final de `club.html` (`window.bcInst`). El ícono tiene como protagonista el logo original de Beer Garden (referencia: `_proyecto/originales/logo.png`, solo 170 px) redibujado con IA en alta calidad, en corona de laureles y lúpulo. La imagen fuente de 1024 px está en `_proyecto/originales/icono-club-1024.png`: de ahí salen los 4 tamaños (el `mask` lleva el arte al ~76 % con el borde extendido para que no lo recorte el círculo de Android). Si algún día hay un logo en alta resolución o vectorial, rehacer el ícono con ese.

## 8. Eventos y entradas
- Cliente en agenda.html elige evento y tipo de entrada → reserva (pendiente) → transfiere → sube foto del comprobante → staff confirma en Pagos → se emiten QR de entradas.
- Etapas de precio por cupo y fecha (preventa, general…). La Agenda muestra solo la etapa vigente.
- Acciones de staff en Pagos: confirmar, anular, reemitir QR (invalida el anterior), cerrar/abrir venta, exportar lista a Excel.
- Venta en puerta: queda pagado e ingresado.
- Puerta sin internet: "Descargar lista" con internet, luego valida offline y sincroniza al volver.
- Fotos de eventos en Storage bucket `eventos`.

## 9. Panel staff.html
- Login con usuario corto (ej. "carlos") + clave; por debajo es Supabase Auth.
- Pestañas: **Puntos · Premios · Eventos · Resumen** (Resumen solo admin). Dentro de Resumen: métricas del Club, últimos movimientos, Horario y agenda (editable), Equipo (crear usuario, cambiar clave, cambiar rol, desactivar/reactivar), actividad del equipo, uso de comprobantes.
- **Instalable como app "BG Staff":** `staff.webmanifest` (id/start_url `staff.html`, standalone, color `#17150f`) + íconos `bgc/staff-*.png` + `apple-touch-icon`. Al final de `staff.html` hay un script que muestra un aviso inferior para instalar: en Android usa `beforeinstallprompt` (botón Instalar); en iPhone explica Compartir → Agregar a inicio. "Ahora no" lo oculta 3 días; al instalar no vuelve a salir.
- Guion de prueba completo con la dueña: `_proyecto/negocio/guion-panel-duena.md` (**ojo:** dice "10 pts por $1"; lo vigente es 1 pt por $1).

## 10. Service Worker (sw.js)
- Registrado en agenda, club y staff.
- Precarga agenda.html, club.html, staff.html y las librerías CDN.
- Fotos/fuentes propias: caché primero. Páginas propias: red primero, caché si no hay internet. Librerías: caché primero.
- Nunca cachea Supabase.
- **Subir `CACHE` en cada publicación** (regla 2).

## 11. Diseño
- Paleta: crema `#f6f3e9` / `#e9e5d9`, tinta (café negro) `#17150f`, verde cerveza, ámbar `#e8b246`. Navidad: rojo `#c8102e` + blanco.
- Tipografía: **Space Mono** (títulos, mayúsculas) + **DM Mono** (texto).
- Elementos propios: zigzag (`fx-zig`), sello girado (`fx-badge`), arco (`fx-arc`), boletos (`fx-ticket`), botones con textura madera/césped que se hunden al presionar (`fx-press`, `btn-grass`), píldoras de categoría deslizantes.
- Fotos: siempre `.webp`, redimensionadas al tamaño real en pantalla, en `bgc/`. **Única excepción:** las texturas `tex-cesped.jpg` y `tex-madera.jpg` (las usan agenda.html y club.html); no borrarlas ni convertirlas sin revisar esas dos páginas.
- Todo pensado para celular (ancho ~430 px). Probar siempre en móvil.

## 12. Marca y textos
- Slogan: **"El ambiente más chill de Ambato."** Usar "chill", nunca "cool".
- Tono: un amigo de Ambato que te invita a salir. Tutear siempre. Frases cortas. Primero el plan y el ambiente, después el producto. Cerrar con una acción (reserva, pide, únete al Beer Club). Máximo 3 emojis y con sentido.
- Palabras sí: chill, el jardín, la terraza, buena vibra, el plan, tu gente, los panas, la jorga, artesanal, bien fría, para compartir, en vivo, te esperamos, desde las 5 pm.
- Palabras no: "estimado cliente", "le invitamos", "experiencia gastronómica", "exquisito", "la mejor rumba", "barra libre", "emborráchate", "el mejor de la ciudad", diminutivos ("cervecita").
- Público: grupos de amigos 22–35 (principal), grupos de mujeres 40–55, parejas 25–40, empresas para fin de año.
- No mostrar ni prometer: menores con alcohol, gente ebria, alcohol + manejar, promos sin condiciones ("válido hasta…"), promesas absolutas. No publicar promos de trago en días de ley seca.
- Promos vigentes: cenas de fin de año desde $11,99 (botella de espumante/vino gratis por cada 10 personas).

## 13. Contexto comercial (no publicar)
33r presta un servicio mensual a Beer Garden: contenido, redes y mantenimiento de la web. Propuesta en `_proyecto/negocio/Propuesta-BeerGarden-33r.pdf`. Indicadores acordados como referencia del mes 1 (se ajustan con la línea base): reservas por WhatsApp y web, pedidos a domicilio desde la web, socios nuevos del Beer Club, socios que vuelven, cupones del juego canjeados, alcance, reproducciones, mensajes, costo por mensaje en pauta.

## 14. Pendientes / ideas
- Pantalla para `ajustar_puntos` (admin) en el panel.
- Costo de envío y zonas de domicilio (hoy se acuerdan por WhatsApp).
- Premio del juego "Atrapa la espuma".
- Resumen en el panel con edades, días y horas de más visitas del Club.
- Opcional: convertir index/carta/domicilio de bundle a HTML normal para editarlos más fácil (pedir permiso antes).
- Corregir el guion del panel a la escala 1 pt por $1.

## 15. Flujo de trabajo esperado
1. Leer este archivo.
2. Entender el pedido; si es ambiguo, preguntar.
3. Editar solo lo necesario.
4. Si tocaste un archivo público: subir `CACHE` en `sw.js`.
5. Probar en local (`python3 -m http.server 8000`).
6. Commit con mensaje claro en español → push a la rama de trabajo. **Solo cuando el usuario diga "publica"** → pasar a `main`.
7. Decirle al usuario qué cambió y qué revisar en el celular (recordar que a veces hay que abrir la página dos veces por el caché).
8. Si el cambio toca la base: entregar el `.sql` nuevo y el paso a paso para correrlo; no asumir que ya se corrió.
