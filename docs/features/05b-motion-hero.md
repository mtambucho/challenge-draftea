# Entrega 5b — Hero del sprite (A1)

**Rama:** `feat/motion-hero` · **Spec:** F7 (A1), F2 (navegación), sección 6 (Trabajo en paralelo) · **Diseño:** `V2_Motion` (fila "Card → detail hero"), `tokens.json → motion.heroTransition` · **Decisiones:** D13, D29, D32, D33.

Es la última parte de la entrega 5. Sale de `main` con las entregas 4 y 5a ya mergeadas. Martín aprobó el enfoque y eligió la opción "B" (D33) antes de empezar a escribir código.

## Qué se hizo

- **`PokemonHero`** (`design_system/components/`) arma los dos extremos del vuelo:
  - el tag `mon-<id>`, la curva `AppMotion.standard` (easeOutCubic) y un `HeroMode` que lo apaga con "reducir movimiento";
  - `transitionOnUserGestures`: el sprite también sigue el gesto de volver deslizando (iOS, macOS) y el back predictivo (Android);
  - la card envuelve su sprite y el detalle envuelve el espacio del artwork con `landing: true`;
  - el extremo del detalle define el `flightShuttleBuilder`, que toma siempre el sprite de la card. En los dos sentidos vuela el sprite.
- **Sin cross-fade (D13):** al llegar, el sprite se reemplaza de golpe por lo que muestra el destino (el artwork o su skeleton). Al volver, el artwork pasa a sprite en el primer frame.
- **Duración (D32):** en Flutter el vuelo dura lo que dura la transición de la ruta. `ReducedMotionPageTransitionsBuilder` ahora usa `AppMotion.heroTransition` (420 ms) al ir y al volver. Se mantiene el tipo de transición de cada plataforma.
- **El mismo destino en loading y loaded (D33):**
  - `PokemonDetailHeroFrame` (apilado) y `PokemonDetailSideHeroFrame` (lado a lado) definen la geometría del hero, y la usan tanto el hero cargado como su skeleton;
  - el espacio del artwork lleva una `GlobalObjectKey` por página: sigue siendo el mismo elemento cuando el estado pasa de loading a loaded, o cuando el ancho cruza 600 dp en pleno vuelo. Sin ella, Flutter aborta el vuelo con un fundido (lo comprueban tres tests);
  - el skeleton del cuadro usa el mismo radio que el placeholder del artwork cargado, así nada cambia en el cuadro si los datos llegan antes que la imagen;
  - el contenido del skeleton arranca donde arranca el contenido cargado. El borde del sheet ahora es parte del marco en los dos layouts.
- **Layouts:** en el apilado el sprite aterriza en el cuadro de 276 dp sobre el borde del sheet. En el lado a lado aterriza en el mismo cuadro, escalado dentro del panel del hero (D29). La card no cambió de layout: solo envuelve el sprite.

## Comportamiento

| Caso | Qué pasa |
|---|---|
| Tap en una card | El sprite vuela al espacio del artwork. Los datos se muestran apenas llegan, también durante el vuelo |
| Datos que llegan en pleno vuelo | El vuelo sigue al mismo rectángulo, sin fundido |
| Error o 404 en pleno vuelo | El destino desaparece (la vista de error y "not found" no tienen artwork) y Flutter desvanece el sprite donde está. La vista de error y el botón de volver funcionan |
| Cambio de ancho en pleno vuelo | El vuelo sigue al cuadro en su nueva posición. Flutter sigue la posición del destino, no su tamaño: si el nuevo ancho escala el cuadro (por ejemplo, de 390 × 844 a 844 × 390, donde mide 270 dp), el sprite aterriza en 276 y salta al tamaño final |
| Volver (botón de la app, atrás del navegador o gesto) | El sprite vuela de vuelta a su card, si la card está construida; si no, se vuelve sin vuelo. Si el detalle apilado estaba scrolleado, o la card quedó bajo el header o fuera de la pantalla pero construida, el vuelo arranca o termina fuera de la vista |
| Adelante del navegador | Como un tap: hay vuelo |
| Entrada directa por URL | No hay vuelo de entrada; al volver, hay vuelo si la card de ese id ya está en el listado |
| "Reducir movimiento" | No hay vuelo: `HeroMode` lo apaga en los dos extremos y la página aparece de golpe. Además, Flutter ya acorta cualquier `AnimationController` al 5 % (21 ms), por eso los tests miran el primer frame |
| Activar "reducir movimiento" en pleno vuelo | El sprite en vuelo desaparece y los dos extremos vuelven a mostrar su contenido en el siguiente frame, sin esperar a que termine la transición de la ruta |
| Listado (F2) | Conserva sus ítems, su scroll y la posición de la card. El Hero solo oculta el sprite de la card mientras vuela |

Lo único que el vuelo oculta durante 420 ms es el artwork, al que representa el sprite que vuela, aunque ya esté en caché: es lo que hace un `Hero` y queda registrado como costo en D33. Texto, tipos y stats no esperan.

El tamaño del sprite en vuelo lo fija el rectángulo del `Hero` (layout de una sola imagen), no un `Transform`. A la vista solo cambian posición y escala. En el primer frame el sprite se ve sin el recorte de la card: son píxeles transparentes, casi no se nota.

## Tests

**Tests existentes que cambiaron (ninguno se colgó):**

- `pokemon_detail_view_test`: el Cubit simulado ahora devuelve `id`, porque la vista lo usa para el tag.
- `app_motion_test`: "keeps the platform durations" pasa a "lasts the hero transition, both ways (D32)", porque la conducta cambió a propósito.

**Tests nuevos (19). Ninguno usa `pumpAndSettle` con un skeleton en pantalla: durante el vuelo se avanza con `pump(duración)`, y `pumpAndSettle` llega recién con el detalle cargado:**

- **Componente (7):** el tag y la curva; el sprite vuela al ir y al volver, y en el destino aparece su propio contenido; sin vuelo con "reducir movimiento", también si se activa durante la ida o la vuelta.
- **App (12):**
  - apilado y lado a lado: el vuelo va al cuadro de 276 dp del skeleton, los datos llegan en pleno vuelo, el cuadro no se mueve, la opacidad sigue en 1 y un frame antes del final el sprite está sobre el cuadro;
  - la vuelta en los dos layouts: un frame antes del final el sprite está sobre su card;
  - el vuelo dura 420 ms;
  - sin vuelo con "reducir movimiento", al ir y al volver;
  - vuelta con vuelo después de entrar por URL;
  - cambio de ancho a través de 600 dp en pleno vuelo, sin fundido;
  - error en pleno vuelo: el vuelo se desvanece y la vista de error funciona;
  - gesto de volver deslizando en iOS: el sprite sigue al dedo;
  - el listado conserva ítems, scroll y posición de la card.

## Cómo se verificó

| Verificación | Resultado |
|---|---|
| `make check` | Pasa: formato sin cambios, análisis sin observaciones; app 267, cliente 71, caché 33, repositorio 53 |
| Mutaciones (se deshace la conducta, se corre el test y se restaura el código) | Sin la `GlobalKey`: fallan los dos tests de "datos en pleno vuelo" (opacidad 0,2 en lugar de 1). Sin `HeroMode`: fallan los dos tests de "reducir movimiento". Después de la revisión: sin la `GlobalKey` falla también el de cambio de ancho, y sin `transitionOnUserGestures` falla el del gesto de iOS. En la primera versión de los tests ninguna de las dos mutaciones hacía fallar nada; se corrigieron hasta que fallaran |
| Web real: `flutter build web --release` en Chrome headless, manejado por DevTools Protocol (clics y capturas a 60, 140, 220 y 320 ms) | 390 × 844 y 1440 × 900: el sprite vuela sobre el skeleton y sobre el hero cargado, con los datos ya visibles; aterriza en el artwork; vuelve con atrás del navegador y vuela de nuevo con adelante. Con `prefers-reduced-motion: reduce`, a los 60 ms el detalle ya está completo, sin sprite en vuelo, y al volver pasa lo mismo |

## Qué no se verificó

- No se miró a ojo en tiempo real con `make run-web` ni en un dispositivo: las capturas muestran cuadros sueltos, no la fluidez del vuelo.
- iOS (el gesto de volver deslizando solo se probó en un widget test), back predictivo de Android y lector de pantalla reales.

## Fuera de esta entrega

- El resto de la fila "Card → detail hero" de `V2_Motion`: el cross-fade del sprite al artwork (D13), el degradado que crece desde la card y el número gigante que entra deslizándose. A1 es solo el `Hero` del sprite.
- La subida del sheet (`motion.sheetRise`), que no está en F7.

## Revisión del PR

Un agente independiente, de solo lectura, revisó el PR #9 con el skill `pr-review`. No encontró nada bloqueante. Se corrigió en la misma rama:

- **Importante, la nota decía que un test cubría el cambio de ancho en pleno vuelo, y no había ninguno:** ahora hay un test. La nota describe qué pasa cuando el cuadro se escala.
- **Importante, había aserciones que pasaban aunque la conducta estuviera rota:** comparar el sprite con su card después de `pumpAndSettle` (ahí ya no hay vuelo) y "no hay vuelo al entrar por URL" (Flutter nunca anima la primera ruta). Se reemplazaron por: el sprite está sobre el cuadro o la card un frame antes del final, y la vuelta tiene vuelo después de entrar por URL.
- **Importante, el error o 404 en pleno vuelo no estaba documentado ni probado:** ahora está en la tabla de comportamiento y tiene test.
- **Menor, sin vuelo con el gesto de volver:** se activó `transitionOnUserGestures`, con test en iOS.
- **Menor, el radio del skeleton del cuadro (12) era distinto del radio del placeholder del artwork (28):** ahora es el mismo.
- **Menor, tests que llamaban a `pumpAndSettle` justo después del tap, con el skeleton en pantalla:** ahora avanzan primero los 420 ms con `pump`.
- **Menor, "reducir movimiento" al volver no tenía test:** ahora tiene.
- **Menor, quedaban sin documentar:** el artwork oculto durante el vuelo (ahora es costo de D33), el vuelo fuera de la vista con el detalle scrolleado, el tamaño fijado por layout y el recorte en el primer frame.

## Corrección posterior del PR #9

`HeroMode` impide iniciar vuelos, pero no detiene uno que ya empezó. Al activar
"reducir movimiento" durante la transición, el sprite seguía moviéndose y el
artwork permanecía oculto hasta que terminaba la animación de la ruta.

Ahora el shuttle observa también la preferencia y deja de dibujarse al activarla.
Los placeholders de los extremos muestran su contenido en ese mismo frame. Con
la preferencia desactivada se mantienen los placeholders por defecto de Flutter.
Dos tests cubren el cambio durante la ida y la vuelta: ambos fallan con la
implementación anterior y pasan con la corrección.

## Esfuerzo real

| Tipo | Tiempo |
|---|---|
| Ejecución automática del agente | Lectura y propuesta: 30/11/2026 (no se midió). Implementación y documentación: desde 2026-12-01 08:13:38 -03 hasta 08:24:18 -03 (`date`). Commits, PR y revisión con un agente independiente (unos 5 min): no medidos con `date`. Correcciones de la revisión: hasta 08:58:29 -03 (`date`, último `make check`). El tiempo entre el resumen y el OK de Martín fue espera, no ejecución |
| Trabajo humano (dirección y revisión) | A completar por Martín |
| Esperas | Build de Web (unos 22 s) y capturas en Chrome (unos 4 × 20 s), incluidos en el tiempo anterior |
