# Entrega 5a — Animaciones sin el Hero

**Rama:** `feat/motion` · **Spec:** F7 (A2 a A5), sección 6 (Trabajo en paralelo) · **Diseño:** `V2_Motion`, `tokens.json → motion`, `V2_List_Collapsed`, `V2_Card`.

Va en paralelo con la entrega 4 (`feat/responsive-web`). A1 (Hero) queda para `feat/motion-hero`, después del merge de la 4. El primer commit registra esta excepción en el spec.

## Qué se hizo

- **A2, shimmer:** `SkeletonShimmer` tiene el único `AnimationController` del shimmer y va una sola vez en `MaterialApp.builder`. Cada `SkeletonBox` pinta la banda (blanco al 7 %, 105°) en las coordenadas de ese ancestro, así todas las de la pantalla van en fase. El controlador corre solo mientras hay al menos un skeleton montado. Cada frame repinta sin reconstruir widgets. Con "reducir movimiento" el skeleton es estático.
- **A3, presión y hover:** `PressableCard` escala a 0,97 al presionar (90 ms) y sube 4 dp con hover (160 ms). El anillo de foco se mueve con la card. Solo se mueve lo que se pinta: el área que recibe el puntero queda fija, así una card que sube no se escapa del mouse. No cambia el layout de la card ni el archivo de la card.
- **A4, header que colapsa:** el header pasa a ser un `SliverPersistentHeader` fijo:
  - el badge se funde en los primeros 40 dp de scroll;
  - el título escala de 48 a 22 pt y se acomoda en una barra de 64 dp;
  - aparece un divisor de 1 dp;
  - en Web, el botón de refresh queda en la barra (D30);
  - los altos se miden con el texto real: con texto al 200 % el header crece y la barra también;
  - "reducir movimiento" sigue D31.
- **A5, barras de stats:** cada barra se llena de 0 a su valor en 600 ms, escalonadas 40 ms de arriba hacia abajo. Se anima la escala horizontal del relleno, dentro de la misma barra. El número y lo que anuncia el lector de pantalla son el valor final desde el principio. Con "reducir movimiento" la barra aparece llena.
- **Tokens:** `AppMotion` suma la escala de presión, la subida del hover, la banda del shimmer y la distancia de fundido del badge.

No se tocaron `pokemon_detail_view.dart` ni `pokemon_detail_hero.dart`. Del detalle solo cambió `pokemon_detail_content.dart`, que le pasa a cada barra su posición.

## Decisiones del agente

- **Sin números que cuentan y sin rebote de resorte**, aunque `V2_Motion` los pide: D13 los deja fuera. Además, contar el número retrasaría mostrar un dato ya disponible (criterio de F7). La presión vuelve con la curva estándar.
- **Las barras arrancan al montarse**, no "cuando se asienta el sheet": la subida del sheet no está en F7.
- **D30 y D31** (botón de refresh en la barra colapsada; "reducir movimiento" en el header). La entrega 4 usó D29 y se mergeó primero: estas eran D29 y D30 y se renumeraron al traer `main`.

## Tests y el shimmer infinito

El shimmer repite, así que `pumpAndSettle` no termina sobre un estado de carga. Se revisaron los 16 `pumpAndSettle` de la app (`app_navigation_test`, `app_motion_test`, `pokedex_view_test`). Ninguno se ejecuta con skeletons en pantalla: los que siguen a una carga lo hacen con el repositorio simulado ya resuelto. Los 197 tests pasaron sin cambios con el shimmer activo en `App`. **No hubo que cambiar ninguno por cuelgue.**

Lo que sí cambió:

- **`pumpApp`** envuelve en `SkeletonShimmer`, como `App`. Sin eso, los tests de vistas nunca habrían ejercitado el shimmer. Su comentario avisa que un estado de carga se avanza con `pump(duración)`.
- **`pokemon_detail_view_test`:** "shows a static skeleton" pasa a "shows a shimmering skeleton" y comprueba que la animación corre. "shows all data, static bars…" pasa a "stat bars", y comprueba el orden del escalonado. Lo que verificaban antes se mantiene.

**Al traer `main` con la entrega 4** sí hubo un test colgado: "nothing overflows at … with 200 percent text" (`pokemon_detail_view_test`), que la 4 agregó. Hacía `pumpAndSettle` después de scrollear, también sobre el estado de carga del detalle, y fallaba en los cuatro tamaños. Para ese estado ahora avanza 2 s con `pump`, que alcanza para que termine el scroll; el estado con datos sigue con `pumpAndSettle`. Sigue verificando lo mismo: sin desbordes en carga y con datos, en los cuatro tamaños.

Tests nuevos (25):

- **Shimmer:** un solo controlador para todos los skeletons; corre y se detiene con ellos; pinta la banda; un estado de carga no se asienta; con "reducir movimiento" o sin ancestro, el skeleton es estático.
- **Card:** escala al presionar y vuelve; sube con hover y baja; recibe el puntero donde estaba, al subir y al presionar el borde; el anillo de foco acompaña; cambio instantáneo con "reducir movimiento".
- **Barras:** se llenan, respetan el escalonado, muestran y anuncian el valor final desde el principio, aparecen llenas con "reducir movimiento" y el largo es proporcional al valor.
- **Header:** estado expandido; fundido del badge a 20 y 40 dp; título escalado y acomodado en la barra de 64 con divisor; botón de refresh en la barra, centrado y que funciona; "reducir movimiento"; texto al 200 % a 390 dp.
- **Vistas:** los skeletons del listado y del detalle comparten el shimmer.

## Cómo se verificó

| Verificación | Resultado |
|---|---|
| `make check` | Pasa: formato sin cambios, análisis sin observaciones; app 248 (después de traer `main` con la entrega 4), cliente 71, caché 33, repositorio 53 |
| `fvm flutter build web --release` | Compila |
| Mutaciones (se deshace la conducta y se corre el test; código restaurado) | Fallan los tests que corresponden en todas: shimmer apagado (6 tests), shimmer con "reducir movimiento", área de toque que sigue la subida o la escala, card y barras con "reducir movimiento", barras sin escalonado, header con "reducir movimiento", header no fijo (4 tests) |

## Qué no se verificó

- **Ver las animaciones en un navegador o un dispositivo:** Chrome headless con `--virtual-time-budget` devolvió capturas en blanco, y no hay Playwright ni Puppeteer instalados. Falta mirarlas con `make run-web` y `make run`: fluidez del shimmer, sensación de la presión y del colapso, y el hover con mouse real.
- iOS, lector de pantalla y teclado reales.

## Fuera de esta entrega

- **A1 (Hero):** va en `feat/motion-hero`, desde `main` después del merge de la 4.
- **Riesgo de conflicto con la entrega 4:** A4 cambia `pokedex_header.dart` y una línea de `pokedex_view.dart`. Si la 4 toca el header para los layouts anchos, la rama que entre segunda resuelve el conflicto.

## Revisión del PR

Un agente independiente, de solo lectura, revisó el PR #7 con el skill `pr-review`. No encontró nada bloqueante ni importante. Se corrigieron sus cuatro observaciones menores:

- **Fase compartida sin test:** ningún test notaba si cada caja barría su propia banda. Ahora `RenderSkeletonShimmer.debugBandCentre` da el centro de la banda en coordenadas globales, y un test comprueba que dos cajas en distintas posiciones tienen el mismo centro.
- **Shimmer en rutas tapadas:** el controlador vive por encima del Navigator, así que nada lo silenciaba. Ahora `SkeletonBox` queda estático mientras su `TickerMode` está desactivado.
- **Medición del header:** ahora mide con el estilo que dibuja `Text` (el `DefaultTextStyle` combinado y la negrita del sistema) y lo suma a la clave del memo. No tiene test: la fuente de los tests ignora el peso, así que un test no fallaría sin la corrección.
- **RTL:** el título y el botón usan `PositionedDirectional`, con test.

Todas, salvo la de la medición, tienen un test que falla al deshacerlas. Con texto al 200 % en horizontal la barra fija puede pasar de 100 dp; queda para el QA manual de la entrega 6.

**Observación en el PR (P3):** si se activaba "reducir movimiento" durante el llenado, las barras no se detenían. `didChangeDependencies` retornaba con la animación en curso antes de consultar la preferencia. Ahora la consulta primero y dibuja la barra llena. `PressableCard` tenía el mismo caso con la presión y el hover, y ahora salta al final. Cada caso tiene un test que falla sin la corrección. El header y el shimmer no lo tenían, porque consultan la preferencia en cada build.

## Esfuerzo real

| Tipo | Tiempo |
|---|---|
| Ejecución automática del agente | Desde 2026-11-30 22:30:05 -03 (`date`, después de leer el spec y el diseño; esa lectura no se midió) hasta 22:39:24 -03 (`date`, antes de escribir esta nota) |
| Trabajo humano (dirección y revisión) | A completar por Martín |
| Esperas | Build de Web (unos 25 s), incluida en el tiempo anterior |
