# Entrega 3 — Offline y caché

**Rama:** `feat/offline-cache` · **PR:** #5 (toda la entrega, en dos etapas) · **Spec:** F3; el estado "offline" de F1 y F2.

## Qué se hizo

**Etapa 1 — `packages/pokemon_cache/`** (sin Flutter y sin depender del repositorio):

- Dos stores de `sembast` separados: páginas por offset (`{id, name}`, `hasMore`, `fetchedAt`) y detalles por id (`fields` opacos, `fetchedAt`). Lectura, escritura y borrado por entrada, `clear` en una transacción y `close`.
- `PokemonCache.open(directory:)`: archivo en mobile e IndexedDB en Web, con import condicional; en Web la función del directorio nunca se llama (D25). `openInMemory()` para tests y como respaldo (D26).
- `schemaVersion = 1`: si la versión guardada difiere, se borra todo al abrir (D17).
- Las fallas salen como `PokemonCacheException`. Una entrada malformada, que no es un mapa o con una fecha fuera de rango se lee como ausente.

**Etapa 2 — integración:**

- **`PokemonRepository`**, cache-first con TTL de 24 h. Devuelve `Fetched<T>`: el dato, si salió de la caché (`isFromCache`) y, si es uno guardado que no se pudo actualizar, la falla (`staleBecause`).
  - Dato vigente: no usa la red.
  - Dato vencido o ausente: va a la red con un timeout total de 10 s, que se suma a los de conexión y recepción del cliente.
  - Si la red falla por cualquier motivo salvo un 404 (sin respuesta, error HTTP, respuesta inválida), devuelve el dato guardado aunque esté vencido.
  - `forceRefresh` va a la red aunque el dato esté vigente. Si falla, también devuelve el dato guardado marcado: con un listado en pantalla, el Cubit lo trata como refresh fallido y conserva el listado; sin listado, lo muestra con el aviso.
  - Un 404 del detalle borra la entrada y lanza "no encontrado".
  - Si la caché falla al leer, se trata como un dato ausente; si falla al escribir o borrar, se ignora.
  - En esta entrega cada pedido se numeraba al empezar (se quitó el 1/12/2026, D36). Uno más viejo no escribe ni borra una clave que ya guardó uno más nuevo: una carga reemplazada por un refresh no pisa la página nueva y un detalle borrado por un 404 no vuelve.
  - El detalle se guarda como `fields` (`CacheMapping`), con los números leídos como `num`.
- **`NetworkStatus`** (`lib/app/`, `connectivity_plus`; en Web, `navigator.onLine`). Los dos Cubits lo consultan solo después de una falla sin respuesta. Responde "offline" solo si el sistema no informa ninguna red; si no puede consultar, responde que hay red.
- **Cubits:**
  - Listado: `PokedexFailure.offline` y el aviso `PokedexSavedData` (`offline` / `couldNotUpdate`). Lo pone cualquier página guardada y lo quita un refresh exitoso. Si llega una página de la red (no de la caché vigente), "offline" pasa a "couldn't update".
  - Detalle: `PokemonDetailFailure` y `PokemonDetailSavedData`.
  - La generación del refresh se vuelve a comprobar después de consultar la red.
- **Vistas:**
  - Estados "No signal in the tall grass" y "Not in your saved Pokédex", con los textos, el ícono `cloud_off` y el color info del diseño.
  - `NoticeBanner` ámbar, con las medidas del banner del diseño, con "Offline — showing saved data" o "Showing saved data — couldn't update".
  - "You're offline." al pie y en el aviso de refresh fallido.
- **Imágenes mobile:** `CacheManager` con 2.000 archivos y 30 días para el sprite y el artwork; en Web, el del navegador (D6, D18).
- **`main`:** abre la caché con `path_provider`, crea `NetworkStatus` y usa la caché en memoria si la base no abre (D26).
- **`StateView`:** el `ConstrainedBox(maxWidth: 290)` del mensaje no limitaba el ancho al medir la altura intrínseca. `SliverFillRemaining` dejaba el estado 44 px más corto y desbordaba cuando no entraba en pantalla, por ejemplo en landscape. Ahora lo resuelve una caja propia, `_MaxWidthBox`, con un test que antes fallaba.

## Cómo se verificó

| Verificación | Resultado |
|---|---|
| `make check` | Pasa: formato, análisis y tests (app 156, cliente 71, caché 33, repositorio 53) |
| `fvm dart test -p chrome` en `pokemon_cache`, dart2js y dart2wasm | 31 en cada uno, 3 contra IndexedDB real. No está en `make check` |
| Mutaciones en el repositorio y el Cubit | Fallan tests al cambiar `<` por `<=` en el TTL, al ignorar el futuro, al quitar el borrado por 404, al quitar el timeout, al ignorar `forceRefresh` y al quitar la comprobación de generación después de consultar la red, al emitir después de cerrar el detalle |
| `flutter build web --release` y `build apk --release` | Compilan (APK de 51,7 MB) |
| Chrome headless contra el build de release y la API real, por DevTools Protocol | Ver abajo |

En Chrome, con un perfil nuevo:

1. La primera visita pide la página 0. Al recargar, **no hay pedidos a la API**: los datos salen de IndexedDB.
2. Se abre el detalle 25 (un pedido). Con "Offline" emulado, el 25 se ve sin pedidos y el 1 muestra "Not in your saved Pokédex".
3. Con `Date.now` adelantado 25 h y `pokeapi.co/api` bloqueado, con red: el listado y el 25 muestran el aviso "Showing saved data — couldn't update"; el 4, no visitado, muestra "Can't reach the server".
4. Con el reloj adelantado y sin red, el 25 muestra "Offline — showing saved data".

Las capturas se revisaron una por una. Se repitió todo después de las correcciones de la revisión, con un perfil nuevo.

## Qué no se verificó

- No se corrió en Android ni en iOS (ni dispositivo ni simulador); iOS tampoco se compiló. La persistencia en archivo, `connectivity_plus` nativo y la caché de imágenes sin red quedan para el QA manual de la entrega 6.
- El límite de la caché de imágenes se verifica con las constantes y con que el sprite use ese `CacheManager`; la configuración interna de `flutter_cache_manager` no es accesible.

## Decisiones tomadas en esta entrega

- **D25:** `pokemon_cache` abre la base. **D26:** si no abre, la app usa la caché en memoria.
- `Fetched<T>` en vez de agregar estado de caché a los modelos de dominio. Cambió la firma de `fetchPage` y `fetchPokemon`.
- El aviso de dato guardado del listado queda hasta un refresh exitoso; "offline" pasa a "couldn't update" cuando vuelve a llegar una página de la red.
- Respaldo ante cualquier falla salvo un 404, incluidos los 4xx como un 429. F3 pedía solo 5xx entre los errores HTTP; Martín aprobó el cambio y se actualizaron F3 y D23.
- `crear-feature`, `pokeapi` y `pr-review` decían que la app nunca afirma "Offline". Se ajustaron a D19.
- "Can't reach the server" y los estados offline comparten ícono y color (los del diseño para offline); los distinguen el título y el texto.

## Revisión del PR (etapa 1)

Revisaron el PR un agente independiente con `pr-review` y una segunda revisión que trajo Martín. Nada bloqueante. Se corrigieron:

- `directory` en Web;
- registros que no son mapas;
- fechas fuera de rango;
- `clear` atómico;
- los `ArgumentError` como `Future` fallido.

## Revisión del PR (etapa 2)

Un agente independiente con `pr-review`. Nada bloqueante. Se corrigió:

- **Refresh durante la primera carga:** usaba `forceRefresh`, que no recurría al dato guardado. Con la red sin responder, mostraba "Can't reach the server" (o, sin red, "nothing saved yet") aunque había una página guardada. Ahora el repositorio también devuelve el dato guardado y el Cubit decide.
- **"Offline — showing saved data" no se iba al volver la red:** ahora pasa a "couldn't update" cuando llega una página de la red.
- **Tests faltantes del detalle:** respaldo ante 5xx, lectura fallida de la caché y cierre mientras se consulta la red. Tres mutaciones que pasaban ahora fallan.
- **Textos y estilo:** el diseño sí definía los textos de apoyo y el estilo de los estados offline y del banner (en `V2_List` y `V2_Detail`; los `V2_S_*` están vacíos). Se usan esos. Un token nuevo, `AppTextStyle.notice`.
- **D19 en el código y los skills:** la documentación de `PokemonNoResponseException` y el checklist de `pr-review`.

Se dejó como está:

- dos comprobaciones de generación en `refresh` que hoy no se pueden alcanzar (el guard `isRefreshing` lo impide); quedan como defensa;
- el commit `09be00f` reúne repositorio, Cubits y vistas: el cambio de firma del repositorio no compila sin adaptar los Cubits, y ya estaba publicado.

## Revisión de Martín (commit `255cb4f`)

Dos hallazgos reproducibles, corregidos con un test cada uno que fallaba antes:

- **Una carga invalidada por un refresh podía pisar la caché nueva:** el Cubit descartaba su resultado, pero el repositorio guardaba los datos viejos como vigentes por 24 h. Ahora se ordenan las escrituras por pedido.
- **Una página vigente de la caché quitaba "Offline" sin haber red:** la falta de `staleBecause` se leía como prueba de conexión. Ahora `Fetched` dice si el dato salió de la caché.

Además, con su aprobación, el respaldo se amplió a cualquier falla salvo un 404 (F3 y D23).

## Esfuerzo real

| Tipo | Tiempo |
|---|---|
| Ejecución automática del agente | Unos 55 min de reloj, el 30/11/2026: etapa 1, 5 min (17:26 a 17:31); spec, rebase y PR, 3 min (18:51 a 18:54); revisión de la etapa 1 y correcciones, 8 min (hasta 19:05); etapa 2, 21 min (19:10 a 19:31); commits y PR, 2 min (19:48 a 19:50); revisión de la etapa 2 y correcciones, 11 min (hasta 20:01). Más unos minutos de lectura previa del spec, sin medir |
| Trabajo humano (dirección y revisión) | 20 min (dato de Martín) |
| Esperas | Unas 1 h 25 min: el resto entre las 17:20 y las 20:02, sobre todo a la espera del merge de la entrega 2 (17:31 a 18:50) y de las aprobaciones |
