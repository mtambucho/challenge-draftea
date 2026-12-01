# Entrega 8 — Offline completo en Web

**Rama:** `feat/web-offline` · **Spec:** F3 (Alcance en Web, Imágenes), opcional P4, S3 · **Decisiones:** D6, D18, D38.

## Qué se hizo

- **`web/pokedex_sw.js`:** service worker escrito a mano, sin dependencias.
  - **La app** (mismo origen): red primero, revalidando contra el servidor; sin red, la copia guardada. Toda navegación sin red recibe el `index.html` guardado.
  - **Motor de Flutter y fuente de respaldo** (`www.gstatic.com/flutter-canvaskit/`, `fonts.gstatic.com`): caché primero.
  - **Imágenes** (`raw.githubusercontent.com/PokeAPI/sprites/`): caché primero, tope de 2.000 (D18), se borran las más viejas.
  - Lo de otros orígenes se pide con CORS. Solo se guardan respuestas 200 legibles: ninguna opaca.
  - **`pokeapi.co` no se intercepta.** Los datos siguen en IndexedDB, a cargo del repositorio.
  - Cachés con versión (`pokedex-app-v1`, `-engine-v1`, `-images-v1`). Al activarse borra las de otra versión y toma el control de inmediato.
- **`web/flutter_bootstrap.js`:** bootstrap propio. No registra el `flutter_service_worker.js` de Flutter (que da de baja al worker de la página) y registra el nuestro. En la primera visita, o cuando cambia el worker, le envía la lista de lo ya cargado para que lo guarde: no hay lista de archivos que mantener. En `flutter run` no se registra.
- **`lib/`:** solo el comentario de `lib/app/image_cache.dart`. `packages/` sin cambios.

## Cómo se verificó

Build `fvm flutter build web --release`, servidor estático local, Chrome 158 headless manejado por el protocolo DevTools (script temporal, fuera del repo). Viewport de 1280 × 900, API real.

| # | Verificación | Resultado |
|---|---|---|
| 1 | Primera visita con red | Worker `activated` y controlando la página. Cachés: 16 archivos de la app, 3 del motor (`canvaskit.js`, `canvaskit.wasm`, Roboto) |
| 2 | Scroll del listado y detalle de Pikachu; después "Offline" de DevTools, servidor apagado y recarga | La app arranca: 24 de 24 sprites servidos por el worker, ningún pedido fallido |
| 2b | Lo mismo en un proceso nuevo de Chrome sin DNS (`--host-resolver-rules`), servidor apagado | Documento, 13 archivos propios y 3 del motor servidos por el worker. 108 sprites vistos, 108 servidos. El detalle abre con su artwork, sin pedidos a la API |
| 3 | URL directa `/#/pokemon/25` sin red, pestaña nueva | Detalle completo con artwork; ningún pedido fallido |
| 4 | `/#/pokemon/150` (no visitado) sin red | Estado de la app "Not in your saved Pokédex" con "Retry" |
| 5 | Con red, servidor con un `index.html` modificado | La página y la caché tienen la versión nueva; el servidor recibió `index.html`, `main.dart.js` y `flutter_bootstrap.js`. Un detalle nuevo carga |
| 6 | Pedidos a `pokeapi.co/api` | 11 respuestas, 0 marcadas como servidas por el worker; 0 URLs de la API en las cachés |
| — | Tope con una copia de prueba (60 imágenes) | Quedaron 60 o 61; se borraron las primeras guardadas |
| — | Versión `v2` en una copia de prueba | Una recarga: cachés `v1` borradas y `v2` completas |
| — | `make check` | Pasa con la rama principal integrada: app 272, cliente 71, caché 33, repositorio 51 |

En el punto 2b, 12 sprites nunca vistos mostraron el placeholder, como define F3. El scroll de la prueba pidió 9 páginas del listado, no 2: el script bajó unos 13.000 dp. Una prueba aparte con el Cubit real a 1280 × 900 confirmó que "cargar más" pide una página cada 1.600 dp de scroll, sin encadenar pedidos. Capturas y `results.json` en `build/qa/` (ignorado por git).

### Correcciones durante la revisión del PR

Probadas en Chrome headless contra el build release, con un servidor que redirige, falla o corta a pedido.

| Hallazgo | Corrección | Resultado |
|---|---|---|
| Navegar a otro archivo del sitio (`/version.json`) pisaba el `index.html` guardado | Solo el documento de la app usa la clave del shell | El shell sigue siendo el HTML; sin red la app abre |
| Una navegación redirigida por el servidor (`/index.html` → `/`) fallaba con `ERR_FAILED` | Se devuelve la redirección al navegador | Termina en `/` con la app cargada |
| El tope de imágenes no se aplicaba si el navegador detenía el worker entre tandas | La primera escritura tras cada arranque también limpia | Con tope 60 y cuatro tandas de 45: 69, 104, 104, 104 (antes 69, 114, 159, 204) |
| Un 503 del servidor no usaba la copia guardada | Los 5xx caen en la caché | `main.dart.js` con 503 se sirve desde la caché |
| Más de 40 fuentes de respaldo podían desplazar al motor | Caché propia para las fuentes; el motor no tiene tope | Sin prueba propia: hoy la app pide una sola fuente |

Quedan declarados en D38, sin corregir: la mezcla de builds si la red se corta a mitad de carga, y la primera visita cerrada antes de dibujar.

## Qué no se verificó

- Safari, Firefox y un teléfono real. Tampoco la app instalada como PWA.
- Un hosting real con HTTPS y sus headers de caché, ni `--base-href` distinto de `/`.
- El tope real de 2.000 imágenes (se probó con 60) y el comportamiento con el almacenamiento lleno.
- Una red lenta: red primero no tiene timeout hacia la caché.

## Fuera de esta entrega

- Almacenamiento persistente (`navigator.storage.persist()`) y aviso de versión nueva.
- Tests automáticos del worker: no hay infraestructura de JS en el repo.

## Esfuerzo real

| Tipo | Tiempo |
|---|---|
| Ejecución automática del agente | 01/12/2026 (`date`, -03): de 11:01 a 11:13 la implementación; después, la revisión del PR y sus correcciones, hasta las 13:01 |
| Trabajo humano (dirección y revisión) | A completar por Martín |
| Esperas | Tres builds de Web (unos 25 s cada uno) y las corridas de Chrome |
