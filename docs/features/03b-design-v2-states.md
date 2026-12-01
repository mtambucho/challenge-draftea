# Entrega intermedia — Diseño v2: estados por caso de red

**Rama:** `feat/design-v2-states` · **Origen:** actualización del diseño del 30/11/2026 (`design/CHANGELOG.md`), pedida por Martín entre las entregas 3 y 4 · **Spec:** F1, F2, F3 (mensajes), F4 (texto grande), F6 (reducir movimiento).

El diseño v2 estaba sin commitear en `main` y viaja en esta rama.

## Qué se hizo

- **Fallas:** tipo sellado `LoadFailure` con tres casos (offline, sin respuesta, servidor) y un único `FailureClassifier`. El clasificador también decide el aviso de datos guardados (`SavedDataNotice`). Solo una falla sin respuesta consulta `NetworkStatus.isOffline()` (`connectivity_plus`), y solo un sistema sin ninguna red da "offline". Si el plugin falla o tarda más de 2 s, se asume que hay red. Ícono y color de cada caso en una sola extensión (D27).
- **Cubits:** reciben el clasificador por constructor. El listado vuelve a comprobar la generación después de clasificar, así un refresh sigue invalidando las fallas en curso. El detalle trata el 404 antes de clasificar.
- **Estados a pantalla completa** (listado y detalle), **pie de "cargar más"** (Retry de 48 dp) y **aviso de refresh fallido** (snackbar flotante, surface3, disco de 32 dp, radio 20, a 24 dp del borde): textos e ícono/color por caso, copiados del diseño.
- **Aviso de datos guardados:** componente `SavedDataBanner` con las dos variantes. Va bajo el header del listado y como pill a la derecha del botón de volver en el detalle. Reemplaza al `NoticeBanner` de la entrega 3, que tenía una sola variante ámbar y en el detalle iba entre el hero y el contenido.
- **Refresh:** en Web, a cualquier ancho, botón circular de 48 dp a la derecha del título. Mientras refresca queda deshabilitado, se anuncia "Refreshing" y muestra un spinner lima de 20 dp. En iOS y Android, solo pull-to-refresh.
- **Reducir movimiento:** `AppMotion.resolve` (duraciones), `AppMotion.animationStyle` (snackbar) y un `ReducedMotionPageTransitionsBuilder` en el tema. Este último congela la transición de página en su valor final y conserva el gesto de volver de iOS.
- **Card:** alto mínimo de 212, nunca fijo. Sprite arriba, en un área recortada, y etiqueta abajo en una `Column` (D28). La grilla arma filas con `IntrinsicHeight`: un nombre largo o el texto escalado agranda toda la fila.
- **Corrección de paso:** `StateView` medía el alto del texto al ancho completo y desbordaba con textos largos en pantallas bajas. La entrega 3 trajo el mismo arreglo; quedó el suyo.

## Reconciliación con la entrega 3

La entrega 3 (PR #5) se mergeó mientras este PR estaba abierto y resolvía en paralelo los casos de red, con enums por feature y `NetworkStatus.isOffline()`. Se hizo merge de `main` en esta rama:

- **De la entrega 3 queda:** la caché y su política, `Fetched` con la señal de dato guardado, las reglas del aviso (lo pone cualquier página guardada, lo quita un refresh exitoso, y "offline" pasa a "couldn't update" cuando llega una página de la red), `NetworkStatus.isOffline()`, la caché de imágenes, la base en memoria si no abre y el arreglo de `StateView`.
- **De este PR queda:** un solo tipo de falla y un solo clasificador para las dos features (D27), con un solo enum de aviso. Quedan también la vista con ícono y color por caso, el banner de dos variantes, el snackbar, el botón de Web, la card y "reducir movimiento".
- **Tests:** los de los Cubits y la app son los de la entrega 3, convertidos al clasificador. Se sumó el caso de "cargar más" descartado por un refresh mientras se clasifica; la entrega 3 ya cubría el de la primera página. `NetworkStatus` suma el timeout.
- **Numeración:** la entrega 3 usó D26 (caché en memoria). Las de este PR pasan a D27 y D28.

## Cómo se verificó

| Verificación | Resultado |
|---|---|
| `make check` | Pasa: formato, análisis sin observaciones; después del merge con la entrega 3: app 197, cliente 71, caché 33, repositorio 53 |
| `fvm flutter build web --release` | Compila, incluido el dry run de Wasm |
| `fvm flutter build apk --release` | Compila: APK de 51,1 MB (antes 50,9), con `connectivity_plus`; la misma advertencia de fuente Cupertino, sin error |
| Mutación: sin el chequeo de generación después de clasificar la página siguiente | Falla el test de "cargar más" descartado por un refresh (antes y después del merge); código restaurado |
| Chrome headless, release, API real, iframe de 390 y 720 px | Listado con el botón de refresh a la derecha del título; 4 columnas a 720 con sprites sobre la etiqueta |
| Chrome con `MAP pokeapi.co 127.0.0.1:9` | "Can't reach the server" con ícono dns ámbar (hay red, no hay respuesta) |

Tests nuevos: el clasificador caso por caso (incluidos timeout con y sin red, DNS con red, error del servidor sin red) y `NetworkStatus` con cada resultado del plugin. En los Cubits: offline en primera página, página siguiente, refresh y detalle, y que un 404 no consulta la red. En widgets, buscando el texto exacto: cada estado, pie, banner y snackbar. Además, botón de refresh en reposo y ocupado, y su ausencia en mobile. También 1, 2 y 3 columnas con texto al 200 %, la card de 163 dp con nombre largo (texto ×1 y ×2) sin superposición, y que "reducir movimiento" da duración cero, transición de página quieta (Android e iOS) y snackbar sin animación. Cada test de reducir movimiento tiene su control con animación.

Capturas en `build/qa/design-v2/` (ignorado por git).

## Qué no se verificó

- Offline real (modo avión) en un dispositivo: se cubre con tests del clasificador y de los Cubits.
- Que el banner aparezca en la app real con datos vencidos (24 h) o sin red: se cubre con los tests de los Cubits y de las vistas.
- iOS, lector de pantalla y teclado reales.

## Fuera de esta entrega

- **Ubicaciones del banner en landscape y escritorio:** llegan con los layouts de la entrega 4. La variante A de escritorio no se implementa (D10).
- **Animaciones** (hero, sheet, shimmer, presión, hover, header, barras): son de la entrega 5 y usan `AppMotion.resolve`. Hoy la app no tiene animaciones propias. Los spinners de progreso siguen girando con "reducir movimiento" porque informan estado, igual que en el sistema.

## Revisión del PR

Un agente independiente, de solo lectura, revisó el PR #6 con el skill `pr-review`. No encontró nada bloqueante. Se corrigió:

- **La transición de página cambiaba la duración normal:** el envoltorio de "reducir movimiento" no pasaba las duraciones del builder de cada plataforma, y toda navegación tardaba 300 ms (iOS usa 500). Ahora pasa duraciones y transición delegada. Con "reducir movimiento", el gesto de volver de iOS sigue funcionando, pero la página no sigue al dedo: se va al soltar.
- **El botón de refresh tenía dos nodos para el lector de pantalla** y el botón quedaba sin nombre. Ahora el nombre ("Refresh" o "Refreshing") está en el nodo del botón.
- **Tests que faltaban:** falla de primera página que se descarta por un refresh mientras se clasifica; detalle cerrado durante la clasificación; duraciones de la transición por plataforma. Se confirmó que cada test falla si se deshace su corrección.
- **`NetworkStatus`:** una lista vacía del plugin o una consulta de más de 2 s se toman como "hay red", para no decir "offline" sin que el sistema lo informe.
- `StatBar` y el contenido del detalle usan `AppBreakpoints.largeTextScale` en vez de repetir 1,5.

Se dejó como está: el alto mínimo de la celda con texto grande a una columna (unos 438 dp, por la proporción de la card; ya estaba antes), los hijos de la grilla cuentan filas para el lector de pantalla, y el snackbar de un refresh lanzado en Web puede verse sobre el detalle si se abrió mientras tanto (es no bloqueante).

## Esfuerzo real

| Tipo | Tiempo |
|---|---|
| Ejecución automática del agente | Inicio: 2026-11-30 19:11:50 -03 (`date`, al agregar la dependencia; la lectura previa no se midió). Fin, con la build de Android: 19:33:22 -03 |
| Merge con la entrega 3 (agente) | Hasta 2026-11-30 21:52:23 -03 (`date`, tras `make check` y la build de Web); el inicio no se midió |
| Trabajo humano (dirección y revisión) | A completar por Martín |
| Esperas | Builds de Web y Android incluidos en el tiempo anterior |
