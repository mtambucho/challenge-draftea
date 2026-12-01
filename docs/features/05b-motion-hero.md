# Entrega 5b — Hero del sprite (A1)

**Rama:** `feat/motion-hero` · **Spec:** F7 (A1), F2 (navegación), sección 6 (Trabajo en paralelo) · **Diseño:** `V2_Motion` (fila "Card → detail hero"), `tokens.json → motion.heroTransition` · **Decisiones:** D13, D29, D32, D33.

Es la última parte de la entrega 5. Sale de `main` con las entregas 4 y 5a ya mergeadas. Martín aprobó el enfoque y eligió la opción "B" (D33) antes de empezar a escribir código.

## Qué se hizo

- **`PokemonHero`** (`design_system/components/`) arma los dos extremos del vuelo:
  - el tag `mon-<id>`, la curva `AppMotion.standard` (easeOutCubic) y un `HeroMode` que lo apaga con "reducir movimiento";
  - la card envuelve su sprite y el detalle envuelve el espacio del artwork con `landing: true`;
  - el extremo del detalle define el `flightShuttleBuilder`, que toma siempre el sprite de la card. En los dos sentidos vuela el sprite.
- **Sin cross-fade (D13):** al llegar, el sprite se reemplaza de golpe por lo que muestra el destino (el artwork o su skeleton). Al volver, el artwork pasa a sprite en el primer frame.
- **Duración (D32):** en Flutter el vuelo dura lo que dura la transición de la ruta. `ReducedMotionPageTransitionsBuilder` ahora usa `AppMotion.heroTransition` (420 ms) al ir y al volver. Se mantiene el tipo de transición de cada plataforma.
- **El mismo destino en loading y loaded (D33):**
  - `PokemonDetailHeroFrame` (apilado) y `PokemonDetailSideHeroFrame` (lado a lado) definen la geometría del hero, y la usan tanto el hero cargado como su skeleton;
  - el espacio del artwork lleva una `GlobalObjectKey` por página: sigue siendo el mismo elemento cuando el estado pasa de loading a loaded, o cuando el ancho cruza 600 dp en pleno vuelo. Sin ella, Flutter aborta el vuelo con un fundido (lo comprueba un test);
  - el contenido del skeleton arranca donde arranca el contenido cargado. El borde del sheet ahora es parte del marco en los dos layouts.
- **Layouts:** en el apilado el sprite aterriza en el cuadro de 276 dp sobre el borde del sheet. En el lado a lado aterriza en el mismo cuadro, escalado dentro del panel del hero (D29). La card no cambió de layout: solo envuelve el sprite.

## Comportamiento

| Caso | Qué pasa |
|---|---|
| Tap en una card | El sprite vuela al espacio del artwork. Los datos se muestran apenas llegan, también durante el vuelo |
| Datos que llegan en pleno vuelo | El vuelo sigue al mismo rectángulo, sin fundido |
| Volver (botón de la app o atrás del navegador) | El sprite vuela de vuelta a su card, si la card está construida; si no, se vuelve sin vuelo |
| Adelante del navegador | Como un tap: hay vuelo |
| Entrada directa por URL | No hay vuelo de entrada; al volver, hay vuelo si la card de ese id ya está en el listado |
| "Reducir movimiento" | No hay vuelo: `HeroMode` lo apaga en los dos extremos y la página aparece de golpe. Además, Flutter ya acorta cualquier `AnimationController` al 5 % (21 ms), por eso los tests miran el primer frame |
| Listado (F2) | Conserva sus ítems, su scroll y la posición de la card. El Hero solo oculta el sprite de la card mientras vuela |

Lo único que el vuelo oculta durante 420 ms es el artwork, al que representa el sprite que vuela. Texto, tipos y stats no esperan.

## Tests

**Tests existentes que cambiaron (ninguno se colgó):**

- `pokemon_detail_view_test`: el Cubit simulado ahora devuelve `id`, porque la vista lo usa para el tag.
- `app_motion_test`: "keeps the platform durations" pasa a "lasts the hero transition, both ways (D32)", porque la conducta cambió a propósito.

**Tests nuevos (13). Ninguno usa `pumpAndSettle` con un skeleton en pantalla; durante el vuelo se avanza con `pump(duración)`:**

- **Componente (5):** el tag y la curva; el sprite vuela al ir y al volver, y en el destino aparece su propio contenido; sin vuelo con "reducir movimiento".
- **App (8):**
  - apilado y lado a lado: el vuelo cae en el cuadro de 276 dp del skeleton, los datos llegan en pleno vuelo, el cuadro no se mueve y la opacidad del vuelo sigue en 1;
  - la vuelta a la card en los dos layouts;
  - el vuelo dura 420 ms;
  - sin vuelo con "reducir movimiento" ni al entrar por URL;
  - el listado conserva ítems, scroll y posición de la card.

## Cómo se verificó

| Verificación | Resultado |
|---|---|
| `make check` | Pasa: formato sin cambios, análisis sin observaciones; app 261, cliente 71, caché 33, repositorio 53 |
| Mutaciones (se deshace la conducta, se corre el test y se restaura el código) | Sin la `GlobalKey`: fallan los dos tests de "datos en pleno vuelo" (opacidad 0,2 en lugar de 1). Sin `HeroMode`: fallan los dos tests de "reducir movimiento". En la primera versión de los tests ninguna de las dos mutaciones hacía fallar nada; se corrigieron hasta que fallaran |
| Web real: `flutter build web --release` en Chrome headless, manejado por DevTools Protocol (clics y capturas a 60, 140, 220 y 320 ms) | 390 × 844 y 1440 × 900: el sprite vuela sobre el skeleton y sobre el hero cargado, con los datos ya visibles; aterriza en el artwork; vuelve con atrás del navegador y vuela de nuevo con adelante. Con `prefers-reduced-motion: reduce`, a los 60 ms el detalle ya está completo, sin sprite en vuelo, y al volver pasa lo mismo |

## Qué no se verificó

- No se miró a ojo en tiempo real con `make run-web` ni en un dispositivo: las capturas muestran cuadros sueltos, no la fluidez del vuelo.
- iOS (gesto de volver deslizando), Android y lector de pantalla reales.

## Fuera de esta entrega

- El resto de la fila "Card → detail hero" de `V2_Motion`: el cross-fade del sprite al artwork (D13), el degradado que crece desde la card y el número gigante que entra deslizándose. A1 es solo el `Hero` del sprite.
- La subida del sheet (`motion.sheetRise`), que no está en F7.

## Esfuerzo real

| Tipo | Tiempo |
|---|---|
| Ejecución automática del agente | Lectura y propuesta: 30/11/2026 (no se midió). Implementación: desde 2026-12-01 08:13:38 -03 hasta 08:24:18 -03 (`date`, con la nota escrita y el último `make check`) |
| Trabajo humano (dirección y revisión) | A completar por Martín |
| Esperas | Build de Web (unos 22 s) y capturas en Chrome (unos 4 × 20 s), incluidos en el tiempo anterior |
