# Spec — Pokédex (challenge Draftea)

**Estado:** borrador, pendiente de aprobación de Martín.
**Enunciado:** [challenge.pdf](challenge.pdf) · **Diseño:** [../design/README.md](../design/README.md) · **Decisiones:** [decisiones.md](decisiones.md)

Este documento es el contrato de lo que se construye. Una vez aprobado, cualquier cambio de alcance se registra acá antes de tocar código. **Si este spec y las referencias de `design/` difieren, prevalece el spec**; las diferencias de comportamiento están registradas en D22.

## 1. Objetivo

Una Pokédex en Flutter para iOS, Android y Web (Chrome) que lista Pokémon de PokéAPI, muestra su detalle y permite ver sin conexión los datos ya visitados, con los límites que se declaran en F3.

El enunciado pide un alcance chico bien resuelto. Por eso este spec separa lo **obligatorio** (sección 4) del **pulido opcional** (sección 5): lo opcional solo se hace cuando lo obligatorio está completo y verificado.

## 2. Requerimientos del enunciado

Los criterios de aceptación citan estos identificadores.

| # | Requerimiento | Sección del PDF |
|---|---|---|
| R1 | Pantalla "Pokédex" con listado obtenido de PokéAPI | Alcance 1 |
| R2 | Cada ítem muestra nombre, identificador e imagen | Alcance 1 |
| R3 | Estados loading, error y empty | Alcance 1 |
| R4 | Paginación | Alcance 1 |
| R5 | Detalle al seleccionar un Pokémon, con datos del endpoint de detalle | Alcance 2 |
| R6 | Funciona online y offline con datos persistidos previamente | Alcance 3 |
| R7 | Manejo de estado con Cubit (`flutter_bloc`) | Alcance 4 |
| R8 | Corre en iOS, Android y Flutter Web (Chrome) | Alcance 5 |
| R9 | Responsive: al menos 2 layouts por ancho | Alcance 5 |
| R10 | Landscape soportado | Alcance 5 |
| R11 | Listado con `GET /pokemon?limit={n}&offset={m}` | Endpoints A |
| R12 | Detalle con `GET /pokemon/{id o name}/` | Endpoints B |
| R13 | Resolver la imagen del listado sin disparar cientos de requests | Nota de Endpoints |
| R14 | Repositorio o archivo comprimido | Entregable |
| R15 | README con instrucciones para mobile y web | Entregable |
| R16 | README con las nueve preguntas obligatorias | Preguntas del README |

## 3. Arquitectura

Cuatro capas. Cada una depende solo de la que tiene debajo.

| Capa | Responsabilidad | Ubicación |
|---|---|---|
| Presentación | Dibuja el estado y traduce gestos en llamadas al Cubit | `lib/<feature>/view/` |
| Lógica | Los Cubits coordinan los estados de cada feature y la interacción: qué se está cargando, qué falló, cuándo pedir otra página | `lib/<feature>/cubit/` |
| Repositorio | Decide entre caché y red, aplica el TTL, convierte las respuestas en modelos de dominio y traduce las fallas a un conjunto cerrado de errores | `packages/pokemon_repository/` |
| Datos | Dos clientes: uno hace las llamadas HTTP y valida la forma de la respuesta; el otro lee y escribe el almacenamiento local | `packages/pokemon_api_client/`, `packages/pokemon_cache/` |

- No hay capas que solo deleguen: no hay casos de uso ni interfaces con una única implementación.
- **Estado (R7):** el estado de las features (datos, carga, errores, paginación) se maneja con Cubit. El estado efímero de la interfaz (posición de scroll, foco, hover, animaciones) queda local en los widgets.
- **Inyección:** `main` abre la caché local (`PokemonCache.open`), crea el cliente HTTP y el repositorio, y lo expone con `RepositoryProvider`. Los Cubits reciben el repositorio por constructor.
- **Estado de la red:** saber si el dispositivo tiene alguna red usa un plugin de Flutter (`connectivity_plus`), así que no vive en los paquetes. Un servicio chico de `lib/app/` lo envuelve; `main` lo crea y los Cubits lo reciben por constructor. Solo se consulta después de una falla sin respuesta, para elegir el mensaje (F3).
- **Persistencia por plataforma:** lo único que cambia entre plataformas es dónde se guarda la base: un archivo en mobile e IndexedDB en Web. `main` pasa cómo obtener el directorio (`path_provider`), sin distinguir plataformas; `pokemon_cache` elige el almacenamiento de cada plataforma, abre la base y aplica la versión de esquema (D25).
- Los paquetes de datos y repositorio no dependen de Flutter. Eso no garantiza que funcionen en Web: se verifica corriendo la app en Chrome (sección 7).

## 4. Alcance obligatorio

Cada criterio se verifica con un test automático o con un paso de QA manual de la sección 7.

### F1 — Listado (R1, R2, R3, R4, R11, R13)

**Contenido**

- Grilla de cards con sprite, número (`#025`, mínimo 3 dígitos) y nombre capitalizado.
- Los datos salen de `GET /pokemon?limit=40&offset=n`.
- El id se extrae de la `url` de cada ítem y con él se arma la URL del sprite: no hay requests adicionales al endpoint de detalle. Cada sprite se descarga como imagen cuando su card entra en pantalla.

**Estados**

- Cargando la primera página: skeletons.
- Error sin datos que mostrar: mensaje y "Retry". El mensaje distingue "sin red", "no se pudo conectar" y "el servidor respondió con error" (ver F3).
- Vacío: "No Pokémon found", con un texto que no depende del gesto ("Refresh to check again.").
- Error al cargar una página siguiente: los ítems cargados se conservan y aparece un reintento al pie.

**Paginación y concurrencia**

- Al acercarse al final se pide la página siguiente. Nunca hay dos pedidos de página a la vez.
- El offset avanza solo después de una carga exitosa. Reintentar usa el mismo offset.
- No aparecen ítems duplicados.
- El final del listado se determina únicamente por la respuesta del servidor (`next == null`). Que una página no esté guardada nunca se interpreta como final: sin red, esa página termina en el reintento al pie.
- Refrescar (pull-to-refresh en mobile, botón en Web, también en el navegador de un teléfono) vuelve a pedir la primera página a la red:
  - mientras dura, el listado visible se mantiene, con un indicador de progreso;
  - si sale bien, el listado se reemplaza por esa primera página;
  - si falla, el listado visible se conserva y aparece un aviso no bloqueante;
  - las cargas que estaban en curso quedan invalidadas: sus respuestas no modifican el listado;
  - los pedidos de "cargar más" durante un refresh se ignoran, no se encolan.

### F2 — Detalle y navegación (R5, R12)

**Contenido**

- Los datos salen de `GET /pokemon/{id}/`: artwork, número, nombre, tipos, altura (m), peso (kg), los 6 stats base con su total y las habilidades, marcando la oculta.

**Estados**

- Cargando, error con "Retry" (con la misma distinción de mensajes que el listado) y artwork faltante (placeholder).
- Pokémon inexistente (la API responde 404): pantalla "not found" con un enlace al listado, sin "Retry". Vale también si había un detalle guardado (ver F3).

**Navegación**

- Dos rutas declaradas con `go_router`: `/` (listado) y, como ruta hija, `/pokemon/:id` (detalle). Al ser hija, el listado queda en la pila debajo del detalle y no se desmonta.
- La URL del navegador refleja la pantalla visible.
- Atrás y adelante del navegador recorren listado y detalle.
- Abrir o recargar la URL de un detalle funciona sin haber pasado por el listado.
- Un parámetro que no es un entero positivo (`/pokemon/abc`, `/pokemon/0`) y cualquier ruta desconocida muestran "not found" con un enlace al listado.
- El botón de volver de la app siempre lleva al listado, también cuando se entró directo al detalle.
- Al volver del detalle durante la sesión, el listado conserva sus ítems y su posición de scroll, tanto con el botón de la app como con atrás del navegador. Los ítems los conserva el Cubit del listado, que vive por encima del router; el scroll, la pantalla que sigue montada. No se conserva después de recargar la página o reiniciar la app.

### F3 — Offline y caché (R6)

Son tres capacidades distintas, con garantías distintas por plataforma:

| Capacidad | iOS y Android | Web |
|---|---|---|
| **1. Datos** ya visitados disponibles sin red | Sí | Sí |
| **2. Imágenes** ya vistas disponibles sin red | Sí, dentro de los límites de abajo | Sí en Chrome, dentro de los límites de abajo |
| **3. Abrir la app** sin red | Sí | Sí en Chrome, después de una visita con red |

**Alcance en Web:** un service worker propio (`web/pokedex_sw.js`, D38) guarda la aplicación, el motor de dibujo de Flutter y las imágenes ya vistas. Después de una visita con red, la app se puede abrir o recargar sin red, también entrando directo a la URL de un detalle visitado. Límites:

- Hace falta una primera visita con red, en un contexto seguro (HTTPS o `localhost`) y en un navegador con service workers.
- Es almacenamiento del navegador: puede vaciarlo si necesita espacio, y el usuario al borrar los datos del sitio. No se pide almacenamiento persistente.
- Está verificado en Chrome de escritorio. Safari, Firefox y un teléfono real no se verificaron (sección 9).
- Los pedidos a `pokeapi.co` no pasan por la caché del service worker: los datos siguen a cargo del repositorio.

**Datos**

- Se guardan las páginas del listado y los detalles ya visitados, con `sembast`: un archivo en mobile e IndexedDB en Web.
- Página: clave = offset (el tamaño de página es fijo, 40). Guarda la lista de `{id, nombre}`, si hay más páginas y la fecha de obtención.
- Detalle: clave = id. Guarda los campos que se muestran y la fecha de obtención.
- La base tiene un número de versión de esquema.

**Imágenes**

- Mobile: `cached_network_image` guarda cada imagen descargada como archivo en el directorio de caché de la app, con tope de 2.000 archivos y 30 días. El sistema operativo puede vaciar ese directorio si necesita espacio.
- Web: el service worker guarda cada sprite y artwork descargado, con tope de 2.000 imágenes; al superarlo borra las más viejas. Solo guarda respuestas completas y válidas. Una imagen nunca vista muestra el placeholder sin red.

**Política: cache-first con TTL de 24 h**

| Situación | Qué pasa | Qué ve el usuario |
|---|---|---|
| Dato guardado y vigente | No se usa la red | El dato |
| Dato guardado y vencido | Se intenta la red con timeout de 10 s | El estado de carga; después el dato nuevo o, si falló, el guardado con el aviso "Showing saved data — couldn't update" |
| Sin dato guardado | Red | Carga; después el dato o el estado de error |
| Refresh | Fuerza la red para la primera página | Lo descrito en F1 |

Reglas:

- Solo una respuesta remota **válida** (HTTP 200 con la forma esperada) reemplaza la entrada guardada. Una falla de red o de validación conserva el último dato válido.
- Si falla la escritura en la caché, la respuesta remota válida se muestra igual.
- **Un 404 tiene precedencia sobre el dato guardado.** Si al actualizar un detalle vencido el servidor responde 404, se muestra "not found" y la entrada guardada se elimina. Ante cualquier otra falla, el dato guardado se usa como respaldo: fallas de transporte, errores HTTP (5xx y también otros 4xx, como un 429 por exceso de pedidos) y respuestas inválidas.
- **Entre pedidos simultáneos del mismo dato no se garantiza el orden de escritura.** Puede quedar guardada la respuesta del pedido que terminó último, aunque haya empezado antes. La pantalla de ese momento no se ve afectada, porque muestra lo que devuelve su pedido y no lo guardado; una visita posterior puede leer la entrada que quedó. En el detalle, eso incluye que un 404 no deje borrada la entrada si otro pedido del mismo detalle responde 200 después, o que un 404 tardío borre un detalle recién guardado. Es una limitación aceptada (D36).
- **La app dice "offline" solo cuando el sistema lo informa.** Si un pedido falla sin respuesta, se consulta el estado de la red del dispositivo (`connectivity_plus`; en Web, `navigator.onLine`). Una falla sin respuesta con red disponible no prueba falta de conexión: puede estar caído el servidor o haber un portal cautivo. Cuatro casos:
  - sin respuesta y el sistema informa que no hay ninguna red (modo avión, WiFi y datos apagados): los estados "offline" del diseño ("No signal in the tall grass" en el listado, "Not in your saved Pokédex" en el detalle);
  - sin respuesta con red disponible (error de conexión o timeout): "Can't reach the server", con "Check your connection and try again.";
  - el servidor respondió con error o con datos inválidos: los títulos del diseño ("Our Pokédex took a tumble" en el listado, "This one got away" en el detalle);
  - 404 en el detalle: "not found".
- El aviso sobre datos guardados dice "Offline — showing saved data" si el sistema informa que no hay red, y "Showing saved data — couldn't update" en cualquier otro caso.
- El estado de la red no se usa para decidir si se intenta un pedido: solo para elegir el mensaje después de una falla. Se implementó en la entrega 3; la rama `feat/design-v2-states` concentró la regla en un único clasificador compartido por el listado y el detalle (D27).
- Un cambio **incompatible** de esquema (por ejemplo, cambiar el tamaño de página) sube la versión y borra la caché al iniciar. Eso elimina todo lo disponible sin conexión hasta volver a visitarlo. Agregar un campo opcional con valor por defecto es compatible y no borra nada.
- El refresh actualiza la primera página; las siguientes siguen la política normal y pueden venir de la caché si están vigentes.

### F4 — Responsive, Web y landscape (R8, R9, R10)

Los layouts dependen del **ancho disponible**. La orientación no se consulta: un teléfono en horizontal recibe el layout que corresponde a su ancho.

**Listado**

| Ancho | Columnas | Con texto escalado a más de 1,5 |
|---|---|---|
| Menos de 600 dp | 2 | 1 |
| 600 a 839 dp | 4 | 2 |
| 840 a 1199 dp | 5 | 3 |
| 1200 dp o más | 6, con el contenido limitado a 1280 dp | 3 |

**Detalle**

| Ancho | Layout |
|---|---|
| Menos de 600 dp | Apilado: hero arriba, contenido debajo, todo en un solo scroll |
| 600 dp o más | Lado a lado: hero a la izquierda, contenido con scroll a la derecha |
| 840 dp o más | Lado a lado, centrado y limitado a 1120 dp |

Un teléfono típico en horizontal supera los 600 dp y por eso recibe el layout lado a lado. Uno más angosto recibe el apilado, que sigue siendo utilizable porque todo scrollea.

**Criterios**

- Rotar o redimensionar no pierde el estado ni la posición de scroll.
- La app no bloquea la orientación.
- Nada queda cortado ni tapado por el notch o las barras del sistema.
- En Web con mouse y teclado: hover en las cards, scrollbar visible, y todo se puede usar con teclado (Tab recorre cards y botones, Enter o Espacio activan, el foco siempre se ve).

**Mobile web**

Es la app Web abierta en el navegador de un teléfono. Se soporta y se verifica en Chrome de Android; Safari de iOS no se verifica (sección 9).

- Recibe el layout que corresponde a su ancho, igual que la app nativa: no hay una rama de código propia para mobile web.
- Refrescar es con el botón junto al título, no con pull-to-refresh (diseño: `V2_List_Web`).
- Con pantalla táctil no hay hover; la card muestra el estado de presión.
- Nada queda tapado por las barras del navegador al aparecer o esconderse durante el scroll.
- Los objetivos táctiles de 48 × 48 dp (F6) valen también acá.

### F5 — Sistema de diseño

Lo visual que no es propio de una pantalla vive en `lib/design_system/` y se reutiliza.

- **Tokens**, tomados de [`design/tokens.json`](../design/tokens.json): colores (incluidos los 6 tintes del listado y los 18 colores de tipo), tipografías y escala de texto, espaciados, radios, duraciones de animación y breakpoints.
- **Tema:** un único `ThemeData` armado con esos tokens. Los widgets leen colores y estilos de texto del tema.
- **Textos:** los textos fijos de la interfaz están en `lib/l10n/arb/app_en.arb`. Los Cubits emiten estados, no textos.
- **Componentes reutilizables**, creados cuando una pantalla los necesita por primera vez: skeleton, card presionable (presión, hover, foco), vista de estado (ícono, título, texto, botón), aviso de datos guardados, grilla responsive, pill de tipo y botón principal.

Qué va en cada lugar:

| Tipo de valor | Dónde vive |
|---|---|
| Constantes visuales compartidas (color, tipografía, espaciado, radio, duración) | Tokens |
| Medidas propias de un layout (alto del hero, proporción de la card) | Constante con nombre en el archivo del widget |
| Datos remotos (nombres de Pokémon, tipos, habilidades) | Se muestran con formato; no van al archivo de textos |
| Código generado (localizaciones) | Fuera de estas reglas |

La regla se cuida en la revisión de cada PR. El chequeo automático es opcional (P8).

### F6 — Accesibilidad y rendimiento

Son verificaciones concretas. No se afirma conformidad completa con WCAG AA.

- Cada card se anuncia con nombre y número; las imágenes decorativas y las marcas de agua quedan fuera del lector de pantalla.
- Los botones de solo ícono tienen nombre accesible.
- Los objetivos táctiles miden al menos 48 × 48 dp.
- Con el texto del sistema al 200 %, listado y detalle no cortan ni superponen texto.
- Los pares de color de texto usan los valores de `tokens.json`, que declara su contraste. Se comprueban tres pares con una herramienta externa: texto principal, texto secundario y texto sobre una pill de tipo.
- Con "reducir movimiento" activo no corre ninguna animación propia de la app (sección 5): el cambio es instantáneo.
- Las listas construyen solo los ítems visibles. No se usa blur ni sombras grandes.
- **Imágenes en mobile:** se decodifican al tamaño en que se muestran.
- **Imágenes en Web:** ese ajuste de decodificación no aplica. La mitigación es el origen: el listado usa el sprite de 96 px, y el artwork grande se pide solo en el detalle.

## 5. Animaciones y pulido opcional

### F7 — Animaciones (obligatorio)

Las animaciones del diseño ([`V2_Motion`](../design/source/V2_Motion.dc.html) y `tokens.json → motion`) son parte del alcance obligatorio (D13). Se hacen en la entrega 5, en dos PRs (ver la sección 6, Trabajo en paralelo), antes del README y el QA.

| # | Animación | Estimación |
|---|---|---|
| A1 | El Pokémon sale de la Pokébola al abrir el detalle. La Pokébola espera en el lugar del artwork mientras carga. Cuando el artwork está listo, se abre en dos mitades, sale una ráfaga de luz (destello y orbes), el Pokémon aparece creciendo como silueta blanca que toma sus colores, y un anillo y unos destellos de estrella cierran la animación. Reemplaza a la transición `Hero` del sprite (D32) | 20 min |
| A2 | Shimmer en los skeletons, con un solo controlador compartido | 15 min |
| A3 | Presión y hover animados en las cards (escala y elevación) | 15 min |
| A4 | Header "Pokédex" grande que colapsa al hacer scroll | 20 min |
| A5 | Barras de stats que se llenan al entrar al detalle | 20 min |

Los estados básicos de presión, hover y foco (cambio de color, borde y anillo) no dependen de esta sección: están en F4 y F5.

### Pulido opcional

Nada de esta subsección es condición de terminado. Se hace con el tiempo disponible, reservando antes el tiempo del README y del QA. Lo que no se llegue a hacer va a "Pendientes" del README.

| # | Pulido | Estimación |
|---|---|---|
| P3 | CI en GitHub Actions: formato, análisis y tests de la app y de cada paquete | 15 min |
| P4 | Offline completo en Web: service worker que guarde la aplicación y las imágenes, para poder reabrirla sin red. **Hecho** en `feat/web-offline` (F3, D6, D38; nota `docs/features/08-web-offline.md`) | 1 a 2 h, con riesgo |
| P8 | Test que falla si aparece un color literal en una pantalla, acotado a colores para evitar falsos positivos | 20 min |

Criterios para toda animación:

- Solo se animan posición, escala y opacidad.
- Las duraciones y curvas salen de los tokens.
- Con "reducir movimiento" activo no corre: el cambio es instantáneo.
- No bloquea la interacción ni retrasa mostrar un dato ya disponible.

## 6. Entregas y tiempo

Una rama y un PR por entrega. Cada entrega deja una nota breve en `docs/features/` (qué se hizo, cómo se verificó, qué quedó afuera); la carpeta se crea con la primera.

| # | Rama | Qué entrega | Estimación |
|---|---|---|---|
| 0 | `chore/project-setup` | Proyecto, los tres paquetes, tokens, tema, fuentes, archivo de textos y un comando único de verificación | 1 h |
| 1 | `feat/pokedex-list` | F1 | 1,75 h |
| 2 | `feat/pokemon-detail` | F2 | 1,25 h |
| 3 | `feat/offline-cache` | F3 | 1,5 h |
| 4 | `feat/responsive-web` | F4 (incluida mobile web) y F6 | 1,5 h |
| 5 | `feat/motion` (A2 a A5) y `feat/motion-hero` (A1) | F7 (animaciones) y, con el tiempo disponible, el pulido opcional | 1,5 h, más el pulido |
| 6 | `docs/readme-and-qa` | README y QA manual de la sección 7 | 1,25 h |
| | | **Obligatorio** (entregas 0 a 6, sin el pulido opcional) | **9,75 h** |

**Entrega intermedia `feat/design-v2-states`** (pedida por Martín el 30/11/2026, entre las entregas 3 y 4): incorpora la actualización v2 del diseño (`design/CHANGELOG.md`): un único clasificador de fallas, estados, pie, aviso de datos guardados y aviso de refresh fallido con el ícono y el color de cada caso, botón de refresh en Web, card con alto mínimo y transiciones de página sin animación con "reducir movimiento". No cambia el alcance: ajusta lo hecho en la entrega 3 al diseño nuevo y prepara la 5 (duraciones centralizadas). Las ubicaciones del aviso en landscape y escritorio llegan con los layouts de la entrega 4.

**Timebox:** se respeta el máximo de un día de desarrollo efectivo indicado por el challenge. Las estimaciones son orientativas y no establecen un límite adicional de horas. Se registra el tiempo real dedicado. Se priorizan los requisitos funcionales, las pruebas y la documentación; el pulido visual se realiza con el tiempo disponible.

**Orden:** las entregas 0 a 4 cubren todo lo que exige el enunciado y se verifican antes de cerrar las animaciones: A1 espera el merge de la 4 (ver Trabajo en paralelo). La entrega 6 (README y QA) tiene su tiempo reservado: ni las animaciones ni el pulido lo consumen.

**Trabajo en paralelo:** las entregas dependen una de otra y cada una espera la revisión de Martín, así que van en secuencia. Hay dos excepciones. La primera es el paquete de caché (entrega 3), que no toca la interfaz y pudo avanzar mientras se revisaba la entrega 2. La segunda es la entrega 5, que se divide en dos PRs (decisión de Martín, 30/11/2026). `feat/motion` lleva A2 a A5 y avanza en paralelo con la entrega 4, porque no cambia el layout del detalle ni el de la card: A3 y A5 animan escala, opacidad y relleno dentro de los componentes existentes. `feat/motion-hero` lleva A1, sale de `main` después del merge de la 4 y es lo último de la entrega, porque A1 tiene que funcionar en el layout apilado y en el lado a lado. El orden de merge entre la 4 y `feat/motion` es indistinto; la rama que entra segunda trae `main` y pasa `make check` antes del merge.

**Registro de tiempo:** cada nota de `docs/features/` anota el esfuerzo real de su entrega, distinguiendo trabajo humano (dirección y revisión), ejecución automática del agente y esperas. El README publica esos datos junto con el tiempo de preparación (análisis, spec, diseño, configuración de IA), declarado por separado. No se afirma que Draftea excluya alguna de esas partes del día permitido.

## 7. Plan de pruebas

**Automáticas, por prioridad**

| # | Qué | Casos |
|---|---|---|
| 1 | Repositorio | Dato vigente (no usa la red); vencido con red (reemplaza); vencido sin red (devuelve el guardado y lo señala); ausente con y sin red; respuesta inválida (conserva el dato anterior); falla de escritura (devuelve igual el dato remoto); 404 con un detalle guardado (lanza "no encontrado" y elimina la entrada); cambio de versión de esquema |
| 2 | Cubit del listado | Primera carga; página siguiente; error y reintento con el mismo offset; final del listado; sin duplicados; refresh que invalida una carga en curso; "cargar más" ignorado durante un refresh; refresh fallido que conserva los ítems; falla sin respuesta con y sin red según el sistema |
| 3 | Cubit del detalle | Éxito, error, not found, dato guardado tras una falla; falla sin respuesta con y sin red según el sistema (mensaje "offline" o "no se pudo conectar") |
| 4 | Parsers | Fixtures locales tomados de respuestas reales: página normal, última página, detalle con uno y con dos tipos, campos opcionales nulos (sin artwork), respuesta con forma inválida, id extraído de la `url` (incluido un id mayor a 10000) |
| 5 | Widgets | Listado en loading, error, empty y con datos; el botón "Retry" llama al Cubit; cantidad de columnas en cada ancho |

**QA manual** (entrega 6; el resultado se anota en el README)

- **Mobile, persistencia** (Android e iOS): cargar dos páginas, recorrer todas sus cards y esperar a que se vean los sprites; abrir un detalle y esperar el artwork; cerrar el proceso; activar modo avión; reabrir. Se ven los 80 ítems con sus sprites y el detalle visitado con su artwork. Seguir scrolleando muestra el reintento al pie, no el final del listado. Un detalle no visitado muestra el estado "offline" ("Not in your saved Pokédex").
- **Mobile, red sin respuesta:** con WiFi conectado a una red sin salida a Internet (o con `pokeapi.co` bloqueado), un detalle no visitado muestra "Can't reach the server", no el estado "offline".
- **Web, datos persistidos:** cargar dos páginas y un detalle; recargar con red. El panel de red no muestra pedidos a `pokeapi.co/api` para esos datos.
- **Web, offline con la app cargada:** cargar dos páginas y un detalle; activar "Offline" en DevTools sin recargar. Se puede ir y volver entre el listado y el detalle visitado; un detalle no visitado muestra el estado "offline".
- **Web, abrir sin red** (build release, servidor estático): cargar dos páginas recorriendo sus cards y abrir un detalle; activar "Offline" en DevTools, apagar el servidor y recargar. La app arranca, el listado muestra los ítems guardados con sus sprites y el detalle visitado se abre con su artwork, también pegando su URL. Un detalle no visitado muestra el estado "offline". Con red de nuevo, se carga la versión del servidor. Ningún pedido a `pokeapi.co/api` figura como respondido por el service worker.
- **Web, navegación:** scrollear el listado, abrir un detalle y volver con el botón de la app: mismo scroll. Repetir con atrás y adelante del navegador. Pegar la URL de un detalle en una pestaña nueva y usar el botón de volver; recargar en el detalle; `/#/pokemon/abc`; `/#/pokemon/99999`; ruta desconocida.
- **Resize** de la ventana pasando por los cuatro anchos, con el listado scrolleado.
- **Mobile web** (se verifica en la entrega 4): en Chrome de un teléfono Android, o en su defecto con la emulación de dispositivo táctil de DevTools, recorrer listado, refresh con el botón, detalle y volver, con el botón de la app y con el gesto o botón atrás del sistema. En horizontal, el layout del ancho correspondiente. Se anota si se usó un teléfono real o emulación.
- **Landscape** en un teléfono: listado y detalle.
- **Texto al 200 %** en listado y detalle.
- **Lector de pantalla** (TalkBack o VoiceOver) recorriendo una card y el detalle.
- **Teclado en Web:** abrir un detalle y volver sin usar el mouse.
- **Reducir movimiento** activado en el sistema: listado y detalle sin animaciones.

## 8. README (R15, R16)

El README está completo cuando tiene:

- [ ] Cómo correr en Android, iOS y Web, con la versión de Flutter.
- [ ] **Arquitectura y escalabilidad:** las cuatro capas y por qué escalan, incluida Web.
- [ ] **Trade-offs del timebox:** las decisiones de [decisiones.md](decisiones.md) que recortan alcance, con los tiempos reales.
- [ ] **Estado y side-effects:** el flujo interfaz → Cubit → repositorio → clientes, y cómo se evita el acoplamiento.
- [ ] **Offline y caché:** qué se guarda, claves, versión, TTL, cómo se resuelve dato guardado contra dato remoto, y las limitaciones de Web.
- [ ] **Flutter Web:** responsive, navegación, rendimiento, interacción de escritorio, mobile web, limitaciones y cómo se mitigarían.
- [ ] **Calidad:** tres decisiones de código limpio, cada una con un archivo del repo como ejemplo.
- [ ] **Testing:** qué se testeó y por qué, y qué tests se agregarían primero.
- [ ] **Git:** granularidad de commits, convención de mensajes, una rama y un PR por entrega.
- [ ] **Pendientes:** la lista priorizada de la sección 9, con cómo se implementaría cada uno.
- [ ] Supuestos, y cómo se usó IA.

## 9. Fuera de alcance

**Pendientes priorizados** (los que pide el README):

1. Offline en Web, lo que falta del opcional P4 (ya hecho): verificarlo en Safari, Firefox y un teléfono real; pedir almacenamiento persistente (`navigator.storage.persist()`); y un aviso cuando hay una versión nueva del service worker.
2. Tests de integración del flujo listado → detalle → sin conexión, y goldens de los estados.
3. Mostrar el dato vencido de inmediato mientras se actualiza, en lugar del estado de carga.
4. Búsqueda por nombre.
5. Español en la interfaz y tema claro.

**Otras exclusiones:** verificación en Safari de iOS (mobile web se verifica solo en Chrome de Android) · favoritos · datos de especie y evoluciones · rutas con generación de código · revisión automática de PRs en GitHub Actions · dos detalles finos de animación del diseño (números que cuentan, rebote físico al soltar; el cross-fade del sprite al artwork dejó de aplicar con D32) · el pulido opcional que no llegue a hacerse · el fade de 150 ms del diseño con "reducir movimiento" (D22).

## 10. Supuestos

| # | Supuesto | Estado |
|---|---|---|
| S1 | Se respeta el "máximo 1 día de desarrollo efectivo" del enunciado, que no precisa horas. Las estimaciones son orientativas y no fijan un límite propio; se registra el tiempo real | Confirmado |
| S2 | El enunciado no dice qué actividades cuentan dentro del día. La preparación se declara por separado, sin afirmar que queda excluida | Confirmado |
| S3 | El offline completo en Web (opcional P4) se hizo con un service worker propio. Queda garantizado en Chrome y después de una visita con red; los límites están declarados en F3 | Confirmado |
| S4 | La app dice "offline" solo cuando el sistema informa que no hay red; ante una falla sin respuesta con red usa "Can't reach the server" (F3) | Confirmado |
| S5 | README y documentación en español; código y commits en inglés; interfaz en inglés | Confirmado |
| S6 | El estado "vacío" existe y está testeado, aunque PokéAPI no lo produce en la práctica | Confirmado |
| S7 | El detalle usa solo `GET /pokemon/{id}/`; no se consultan otros endpoints | Confirmado |
| S8 | "Web (Chrome)" del enunciado incluye Chrome en un teléfono: mobile web se soporta y se verifica en la entrega 4; Safari de iOS queda sin verificar | Confirmado |

## 11. Definición de terminado (para cada entrega)

1. Cumple los criterios de aceptación de su feature. Las animaciones (F7) son obligatorias; el pulido opcional no es condición de terminado.
2. El comando de verificación pasa: formato, análisis y tests de la app y de cada paquete.
3. Tiene su nota en `docs/features/`, con el esfuerzo real, y, si hubo un trade-off, su entrada en `decisiones.md`.
4. Martín leyó el resumen y aprobó: recién ahí se commitea y se abre el PR.
5. Martín hace el merge. **Nada entra a `main` sin su aprobación.**
