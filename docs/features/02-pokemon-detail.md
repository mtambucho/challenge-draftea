# Entrega 2 — Detalle y navegación

**Rama:** `feat/pokemon-detail` · **Spec:** F2; F3 (errores y textos); F5 (componentes nuevos).

## Qué se hizo

- **Cliente:** `getPokemon(id)`, con `GET /pokemon/{id}/`. El parser extrae solo id, nombre, altura, peso, tipos por slot, los seis stats, habilidades con su flag de oculta y artwork. Valida campos obligatorios, slots únicos y el conjunto de stats; distingue artwork `null` de clave ausente. Ignora los demás campos. **El 1/12/2026 se quitaron tres de esas validaciones (D35).**
- **Repositorio:** `PokemonDetail` y `PokemonAbility` inmutables, conversión de unidades a m/kg y total de stats; `fetchPokemon(id)` reutiliza la traducción de errores del listado, incluido 404. Solo red; la política de caché entrará acá sin cambiar la firma que usa el Cubit.
- **Presentación:** Cubit con estados sellados; Page con `BlocProvider(create:)` y View separada. Carga con skeleton estático, errores recuperables con Retry, not found con enlace al listado sin Retry y placeholder para artwork nulo o fallido. Las cargas y reintentos repetidos no duplican pedidos; una respuesta posterior al cierre no emite estados.
- **Navegación:** `MaterialApp.router`, rutas con nombre y hash; detalle hijo del listado. El Cubit del listado sigue por encima del router. La card navega con `goNamed`; volver desde el detalle siempre va al listado. Id inválido y ruta desconocida muestran not found. La clave por id recrea el Cubit al cambiar de Pokémon.
- **Diseño:** hero y contenido separados, apilados en un scroll; pill de tipo, barra estática y placeholder con aro punteado reutilizables. Se agregaron tokens de alto de pill, barra y tipografía del número del hero.

## Cómo se verificó

| Verificación | Resultado |
|---|---|
| `make check` | Pasa: formato sin cambios, análisis sin observaciones; 117 tests de app, 71 de cliente, 17 de repositorio |
| `fvm flutter build web --release` | Compila, incluido el dry run de Wasm |
| `fvm flutter build apk --release` | Compila: APK de 50,9 MB; advertencia de fuente Cupertino del stack Material, sin error |
| Mutación de ruta (`id <= 0` → `id < 0`) | El test de `/pokemon/0` falla; validación restaurada y suite verde |
| Mutaciones del artwork (tras la revisión del PR) | Mostrar siempre el placeholder hace fallar los dos tests nuevos con URL; un `errorWidget` vacío hace fallar el de descarga fallida. Código restaurado |
| Historial en Chrome headless, release, 390 × 844 (tras la revisión) | Listado scrolleado → card → atrás del navegador: listado con el mismo scroll; adelante: el mismo detalle. Botón de la app: listado con el mismo scroll. Carga directa de `/#/pokemon/25` y botón de la app: listado |
| Chrome headless, release y API real | Capturas revisadas de `/#/pokemon/25`, `/6`, `/10264`, `/abc` y `/99999`; artworks reales de Pikachu y Charizard, placeholder en 10264 y not found sin Retry en las dos últimas |
| API bloqueada en Chrome | Con `--host-resolver-rules="MAP pokeapi.co 127.0.0.1:9"`, muestra “Can't reach the server” y Retry |

Los fixtures se bajaron con curl y se recortaron: ids 25, 6 y 10264 (artwork realmente nulo); el inválido es el 25 sin `stats`. Los tests cubren parser, mapeo y cada error, Cubit/reintentos, cada estado visible, navegación, conservación de instancia/ítems/página/scroll y cambio de id. El test a 390 × 844 y texto al 200 % detectó un desborde del placeholder: el aro ahora cede espacio al texto; pasa sin overflow.

QA servido con `python3 -I -m http.server` en 8765 y un iframe de **390 px** desde 8766. Se intentaron presupuestos virtuales de 30.000 a 120.000 ms; hubo capturas en blanco y otras con artwork aún cargando. Se repitieron y se completaron con DevTools de Chrome headless y espera real de 12 s. Las capturas finales usan viewport de 500 × 1400 e iframe de 390 × 1400. Sin solapamientos observados; el nombre largo y el peso de 10264 envuelven sin recortarse. Logs completos, capturas y helper local en `build/qa/pokemon-detail/` (ignorado por git).

## Qué no se verificó

- Teclado en Web: el historial se probó con eventos de mouse y `history.back()`/`history.forward()` por DevTools.
- Ejecución en dispositivos/simuladores, iOS, landscape, lector de pantalla y teclado real. Android solo se compiló.
- Error HTTP 5xx real en Chrome y artwork que falla en la red: el error del servidor tiene test de widget, y el placeholder nulo y el de descarga fallida tienen test.

## Decisiones tomadas en esta entrega

Ninguna cambia el spec. `docs/decisiones.md` solo suma a D22 el estado not found.

- **Parser estricto en lo consumido:** seis stats únicos, tipos ordenados por slot, unidades enteras no negativas y artwork obligatorio pero nullable. Evita aceptar datos incompletos como un detalle válido.
- **Cubit con estados sellados y una carga en curso:** los estados llevan datos distintos; Retry solo actúa sobre errores recuperables. Router de vida estable en `App` y clave por id para evitar reutilizar un detalle anterior.
- **Presentación:** medidas con un decimal; barras sobre 255, según el diseño; hero y comienzo redondeado de la sheet comparten el área de solapamiento para pintar el artwork por encima, sin animarlo. Con texto grande se apilan medidas y barras para evitar desbordes.
- **Textos nuevos sin referencia de diseño:** “Pokémon not found”, “We couldn't find that Pokémon. Head back to the Pokédex to choose another.” y “Back to Pokédex”. Unifican 404, id inválido y ruta desconocida, con salida clara al listado. Quedan registrados como sexta diferencia en **D22**.
- **Botón de volver con `goNamed`:** cumple “siempre lleva al listado” y conserva el scroll, pero suma una entrada al historial. Después de usarlo, atrás del navegador vuelve al detalle, igual que un enlace en cualquier web. Un `pop()` no lo evita: `go_router` 18.1.5 también lo informa como entrada nueva. Evitarlo pediría llamar a `history.back()` con código solo para Web y saber si la entrada anterior es el listado; no se hace.
- **Resto de textos:** error del detalle, Artwork unavailable, HEIGHT, WEIGHT, Base stats, Total, abreviaturas de stats, Abilities y Hidden salen del diseño y se centralizan en el ARB; las unidades se incluyen en formatos localizados. El error sin respuesta reutiliza el texto del spec. Tipos y habilidades remotos usan `DisplayFormat.name`.

## Fuera de esta entrega

Caché/persistencia y diagnóstico de red (entrega 3), layout lado a lado (4) y animaciones propias (5). Sin nuevos endpoints ni precarga de detalles.

## Esfuerzo real

| Tipo | Tiempo |
|---|---|
| Ejecución automática del agente | Inicio: 30/11/2026 17:21:58 -03 (`date`). Fin: 2026-11-30 17:39:43 -03 (`date`); unos 18 minutos de reloj, incluye lecturas, implementación, tests, builds y QA |
| Correcciones tras la revisión del PR (agente) | Inicio: 2026-11-30 18:41:23 -03; fin: 18:45:34 -03 (`date`). Incluye la prueba de historial en Chrome, los tests del artwork, D22 y el ARB. La revisión independiente previa no se midió |
| Trabajo humano (dirección y revisión) | A completar por Martín; no medido por el agente |
| Esperas | Dependencias, compilaciones y capturas incluidas en el tiempo de reloj anterior; sin medición separada ni suma doble |
