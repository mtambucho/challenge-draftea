# Entrega 1 — Listado

**Rama:** `feat/pokedex-list` · **Spec:** F1; F3 (solo errores y textos); F5 (componentes que estrena esta pantalla).

## Qué se hizo

- **`pokemon_api_client`:** `PokemonApiClient.getPokemonList` (`GET /pokemon?limit&offset`) con `dio`, timeouts de 10 s para conectar y para recibir, y tres errores propios: sin respuesta, HTTP con error y formato inválido. El cuerpo se pide como texto y se decodifica en el cliente, para que un JSON roto sea "formato inválido" y no una falla de transporte. El parser valida tipos y campos obligatorios y extrae el id de la `url`.
- **`pokemon_repository`:** `PokemonListItem` (id, nombre, URL del sprite armada en una sola función), `PokemonPage` (`items`, `hasMore`), los tres errores del repositorio (`PokemonNoResponseException`, `PokemonBadResponseException`, `PokemonNotFoundException`) y `fetchPage(offset, forceRefresh)`. Va solo por red; `forceRefresh` ya existe para que la caché de la entrega 3 entre sin cambiar al Cubit.
- **`lib/pokedex/`:** `PokedexCubit` y una `PokedexPage` que consume la instancia creada en `App`, por encima de `MaterialApp`. `PokedexView` tiene:
  - skeletons al cargar la primera página;
  - error sin datos con "Retry", que distingue "Can't reach the server" de "Our Pokédex took a tumble";
  - vacío ("No Pokémon found");
  - "Loading more…" y "Couldn't load more" con "Retry" al pie, sin perder los ítems;
  - pull-to-refresh, y botón de refresh en Web con su indicador de progreso;
  - un aviso no bloqueante (snackbar) cuando el refresh falla.
- **Concurrencia del Cubit:** nunca hay dos pedidos de página a la vez. El offset avanza solo después de una carga exitosa. No hay ids repetidos. El final del listado lo marca solo `next == null`. Cada refresh incrementa una generación que invalida las cargas en curso. "Cargar más" durante un refresh se ignora y no se encola. Después de un error de página, la carga espera al "Retry": no se reintenta sola al scrollear.
- **`lib/design_system/`:**
  - componentes nuevos: `SkeletonBox` (estático), `PressableCard` (presión, hover y foco de teclado con anillo lima de 3 dp a 3 dp del borde), `StateView`, `PrimaryButton` y `ResponsiveSliverGrid` (usa `AppBreakpoints.listColumns` y limita el contenido a 1280 dp);
  - tokens nuevos: `focusRing`, `cardStroke`, `AppSizes`, y los estilos `cardNumber`, `watermark`, `bodyStrong` y `caption`;
  - `DisplayFormat` para `#025` y los nombres capitalizados.
- **`main`** crea el cliente y el repositorio y los inyecta con `RepositoryProvider`.

## Cómo se verificó

| Verificación | Resultado |
|---|---|
| `make check` | Pasa: formato sin cambios, análisis sin observaciones. Tests: 83 de la app, 23 del cliente y 10 del repositorio |
| `flutter build web --release` | Compila |
| App en Chrome headless (build de release, API real) | Capturas a 390, 700 y 1440 dp: 2, 4 y 6 columnas, sprites reales y contenido centrado a 1280 dp en 1440. Con `pokeapi.co` bloqueado, la pantalla muestra "Can't reach the server" con "Retry" |
| Tests contra mutaciones | Sin el chequeo de generación ni la deduplicación, fallan 4 tests del Cubit |

- Los fixtures son respuestas reales del 30/11/2026, recortadas: página 0, última página (`offset=1320`, `next: null`, ids 10324 a 10326) y una página a la que le falta una `url`.
- La captura a 700 dp mostró que el sprite a 2x pisaba el número en las cards angostas. Se corrigió: la celda nunca baja de los 212 dp de la card de teléfono. Lo cubre un test.

## Qué no se verificó

- No se corrió en Android ni en iOS (ni dispositivo ni simulador). Tampoco se compiló para esas plataformas en esta entrega.
- En Chrome no se probó a mano el scroll hasta la página siguiente, el pull-to-refresh, el hover ni el teclado. Esos comportamientos los cubren tests de widgets, no una prueba en el navegador.
- Texto al 200 %, lector de pantalla real y landscape: son de la entrega 4.

## Decisiones tomadas en esta entrega

Ninguna cambia el spec. Se proponen para `decisiones.md` si Martín lo considera.

- **Un solo `retry()` en el Cubit.** Reintenta lo que falló: la primera página o la siguiente, siempre con el mismo offset.
- **Después de un error de página no hay reintento automático al scrollear.** Así el pie no parpadea entre error y carga sin red.
- **Estado del listado como una clase, no `sealed`.** Los ítems sobreviven a errores de página y a refreshes, así que todos los estados llevan los mismos datos (CLAUDE.md pide `sealed` solo cuando difieren).
- **Un 404 en el listado se muestra como "error del servidor".** El "not found" es de F2. El repositorio igual traduce el 404 a `PokemonNotFoundException`, de forma uniforme.
- **Refresh sin listado visible** (cargando o en error): reinicia la carga de la primera página con skeletons, e invalida la carga anterior.
- **Texto del vacío:** "This patch of grass is empty. Refresh to check again." El diseño decía "Pull down", que en Web no aplica.
- **Textos al pie y en el aviso de refresh** distinguen "sin respuesta" de "error del servidor", como pide F3 para los errores, y ninguno dice "Offline".
- **Sin animaciones:** la imagen no hace fade (`fadeInDuration: 0`); presión y hover cambian color y borde, sin escala ni desplazamiento (eso es P7).
- **Header grande fijo, que scrollea con el contenido.** El colapso es P6.
- **Celda de la grilla:** proporción 173 × 212 con 212 dp de alto mínimo.
- **`bodyLarge` del tema pasa a Inter 600**, para el título del aviso al pie. Es la única ranura del tema que cambia de valor.

## Fuera de esta entrega

Caché y persistencia (entrega 3), router y detalle (entrega 2), animaciones (pulido), scrollbar visible y verificación de texto grande (entrega 4).

## Esfuerzo real

| Tipo | Tiempo |
|---|---|
| Ejecución automática del agente | Unos 16 minutos de reloj (16:09 a 16:25 del 30/11/2026), incluidas las compilaciones y las capturas |
| Trabajo humano (revisión de esta entrega) | A completar por Martín |
| Esperas | A completar |
