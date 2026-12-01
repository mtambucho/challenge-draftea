# Entrega 5b — A1: el Pokémon sale de la Pokébola

**Rama:** `feat/motion-hero` · **Spec:** F7 (A1), F2 (navegación), sección 6 (Trabajo en paralelo) · **Diseño:** `V2_Motion` (fila "Card → detail hero"), `tokens.json → motion` · **Decisiones:** D13, D29, D32, D33.

Es la última parte de la entrega 5. Sale de `main` con las entregas 4 y 5a ya mergeadas.

## Historia de la entrega

1. **Hero del sprite.** La primera versión hacía lo que pedía A1: el sprite de la card volaba al lugar del artwork. Tenía su PR (#9) y una revisión independiente, con todas las correcciones aplicadas. Martín agregó después una corrección propia (`00bb960`): `HeroMode` no detenía un vuelo ya iniciado si se activaba "reducir movimiento" en plena transición. Esa corrección quedó sin efecto con el paso 3, que quita el `Hero`. La Pokébola cubre el caso equivalente: si "reducir movimiento" se activa a mitad de la apertura, salta al final, con test.
2. **Prueba en la web.** Martín vio dos problemas. El sprite aterrizaba y, mientras bajaba el artwork, aparecía un cuadrado oscuro. Además, el salto del pixel art al dibujo oficial se veía mal; como D13 excluye el cross-fade, no había cómo suavizarlo.
3. **Cambio de alcance (D32).** Martín decidió reemplazar el `Hero` por la salida del Pokémon desde la Pokébola, como en los juegos, y aportó el PNG de la Pokébola. Primero se probó una versión con humo. Siguiendo sus referencias, la versión final la reemplaza por la apertura en dos mitades con luz. Antes del código se actualizaron el spec (A1) y las decisiones.

Del `Hero` quedan dos cosas: la geometría compartida entre el skeleton y el hero cargado (D33), que ahora mantiene quieta a la Pokébola, y la clave global del cuadro del artwork. Se revirtieron el componente `PokemonHero`, el envoltorio del sprite en la card y la duración fija de las transiciones de página (la antigua D32).

## Qué se hizo

- **`PokeballReveal`** (`design_system/components/`):
  - **Mientras espera:** la Pokébola hace un vaivén horizontal (`AppMotion.pokeballWobble`, 1,4 s, con pausa).
  - **Cuando llega el hijo,** en `AppMotion.pokeballOpen` (1 s):
    - las dos mitades, cortadas por la franja de la imagen, se separan y se desvanecen;
    - sale un destello con 8 orbes de luz que se alejan del centro;
    - el hijo crece desde el centro: primero como silueta blanca, una copia teñida que se desvanece;
    - un anillo se expande y tres destellos de estrella cierran la animación.
  - Solo se animan posición, escala y opacidad: nada gira.
  - Con "reducir movimiento", la Pokébola queda quieta y el hijo aparece de una vez, sin luz. Si "reducir movimiento" se activa a mitad de la apertura, salta al final.
- **`PokemonDetailArtwork`:** el cuadro del artwork, en el skeleton y en el hero cargado.
  - Resuelve la imagen por su cuenta (con `CachedNetworkImageProvider` y la caché de la app; en mobile se decodifica al tamaño mostrado) y le pasa a `PokeballReveal` el artwork cuando está listo.
  - Si no hay artwork o falla la descarga, pasa "Artwork unavailable", que sale sin silueta.
  - Lleva una `GlobalObjectKey` por página: es el mismo elemento en loading y loaded, apilado y lado a lado. Así la Pokébola no se reinicia cuando llegan los datos ni cuando cambia el ancho.
- **Skeleton del hero (D33):** misma geometría que el hero cargado. En el cuadro de 276 dp está la Pokébola, no el bloque de skeleton.
- **Asset:** `assets/images/pokeball.png`, reducido de 1044 × 1280 a 384 × 471 px (85 KB). Su proporción está en `PokeballReveal.assetAspectRatio`, así la Pokébola ocupa su lugar antes de que cargue la imagen.
- **Sin cambios:** la card no se anima al tocarla y las transiciones de página usan la duración de cada plataforma.

## Tests

- **Componente (7):** el vaivén mueve solo en horizontal; la apertura (las mitades se separan, hay luz, el hijo crece y queda a escala y opacidad 1); la silueta que se desvanece; un placeholder sin silueta; la apertura cuando el hijo está desde el principio; "reducir movimiento" quieta y al instante; "reducir movimiento" a mitad de la apertura.
- **Detalle (6, en lugar de los 2 del artwork):** la URL va por la caché de imágenes y se decodifica al tamaño; la Pokébola espera mientras baja el artwork; el Pokémon sale cuando el artwork está listo; libera su copia de la imagen como un `Image` común; una descarga fallida muestra el placeholder; la Pokébola espera mientras carga el detalle. Las imágenes se reemplazan en los tests por `PokemonDetailArtwork.imageFor`: una que no termina, una que falla y un PNG de 1 × 1.
- **Navegación (3):** en los dos layouts, la Pokébola espera en el cuadro y se abre en el mismo lugar y con el mismo estado al llegar los datos; sigue esperando al cambiar el ancho.
- **Revertidos a `main`:** el test de duraciones de `ReducedMotionPageTransitionsBuilder` y los tests de navegación del `Hero`.
- **Shimmer y vaivén:** los dos son infinitos, así que ningún test llama a `pumpAndSettle` mientras se ve un skeleton o la Pokébola esperando. Los tests existentes no se colgaron.

## Cómo se verificó

| Verificación | Resultado |
|---|---|
| `make check` | Pasa: formato sin cambios, análisis sin observaciones; app 262, cliente 71, caché 33, repositorio 53 |
| Mutación: sin la `GlobalKey` del cuadro | Fallan los tres tests de "misma Pokébola" (dos layouts y cambio de ancho) |
| Cuadros renderizados en un test temporal (borrado), cada 70 a 100 ms | Apertura, orbes, silueta blanca, colores con anillo y estrellas; sirvió para ajustar la intensidad de la luz y el orden de las capas |
| Web, por Martín (`make run-web` y después `--profile`) | Vio el `Hero` y pidió el cambio. Con la Pokébola en modo profile: "así anda muy bien la velocidad" |

## Qué no se verificó

- iOS, Android y lector de pantalla reales.
- La animación con "reducir movimiento" en un navegador real (está cubierta por tests).

## Fuera de esta entrega

- El resto de `V2_Motion` "Card → detail hero" (el degradado que crece desde la card y el número que entra deslizándose) y la subida del sheet.
- **Imagen del listado:** Martín preguntó por una imagen menos pixelada. No hay versión intermedia en el repositorio de sprites. El artwork y HOME pesan entre 80 y 145 KB por imagen, contra 0,6 a 3 KB del sprite, y en Web no se pueden decodificar más chicos. Se deja el sprite, que es el estilo del diseño.

## Segunda revisión del PR

Un agente independiente, de solo lectura, revisó de nuevo el PR #9 con `pr-review`, ya con la Pokébola. No encontró nada bloqueante. Se corrigió en la misma rama:

- **Importante, fuga de memoria:** el listener del `ImageStream` recibe su propia copia de la imagen y no la liberaba. Ahora la libera. Un test compara las copias abiertas con las de un `Image` común: sin la corrección queda una de más.
- **Menor, curva escrita a mano:** el vaivén usaba `Curves.easeInOut`. Ahora la toma de `AppMotion.pokeballWobbleCurve`.
- **Menor, rendimiento:** las animaciones derivadas de las mitades y de la silueta se creaban en cada frame; ahora se crean una vez. Además, `PokeballReveal` tiene su propio `RepaintBoundary`, así el vaivén infinito no repinta el detalle que lo rodea.
- **Menor, clave del cuadro:** era `GlobalObjectKey(cubit)` y ahora es una `GlobalKey` propia del `State` de la vista.
- **Menor, estado global en tests:** `PokemonDetailArtwork.imageFor` se restaura después de cada test del archivo, no solo en el grupo del artwork. El estado del cuadro volvió a ser privado y se quitó un campo `@visibleForTesting` sin uso.
- **Menor, restos:** comentarios del `Hero` en el skeleton, un stub sin uso, un test que solo verificaba la ausencia de `Hero` y una aserción que no discriminaba. D13 y las exclusiones del spec ya no nombran el cross-fade del sprite.

**Para decidir (Martín):** la apertura de 1 s también corre cuando el artwork ya está en caché. Hoy está documentado como costo en D32; se podría mostrar directo en ese caso.

El merge de la rama trae un commit de merge que no sigue Conventional Commits: se resuelve mergeando el PR con squash.

## Esfuerzo real

| Tipo | Tiempo |
|---|---|
| Ejecución automática del agente | Hero, PR y revisión: de 08:13 a 08:58 (`date`, 01/12/2026). Arreglo del sprite y Pokébola, con docs: de las 09:00 aproximadamente (sin `date` al empezar) a 09:39:31 -03 (`date`). Segunda revisión y correcciones: hasta 09:51:11 -03 (`date`). La lectura y la propuesta del 30/11 no se midieron |
| Trabajo humano (dirección y revisión) | A completar por Martín: incluye la revisión en la web y las referencias de la animación |
| Esperas | Builds de Web (unos 25 s cada uno), capturas y respuestas de Martín |
