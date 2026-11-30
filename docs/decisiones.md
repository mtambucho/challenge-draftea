# Decisiones y trade-offs

Registro breve de cada decisión que cambia el resultado: qué se eligió, por qué y qué cuesta. Se actualiza en la misma entrega en que se toma la decisión. El alcance está en [spec.md](spec.md).

**Estado:** borrador, pendiente de aprobación de Martín.

## Mediciones en las que se apoyan

Tomadas el 30/11/2026 con `curl` contra la API pública. Son observaciones de ese día sobre un Pokémon (id 25), no propiedades garantizadas de la API.

| Qué | Valor observado |
|---|---|
| `GET /pokemon/25/` | 350.806 bytes, de los cuales 325.413 corresponden al campo `moves` |
| `GET /pokemon?limit=2&offset=0` | Header `cache-control: public, max-age=86400`; `count` de 1.351 |
| Ids en el listado | Consecutivos hasta 1025; después saltan a 10001 y siguientes |
| Sprite `sprites/pokemon/25.png` | 597 bytes |
| Artwork `official-artwork/25.png` | 118.057 bytes |

Verificaciones hechas en la entrega 0, con Flutter 3.50.1:

| Qué | Resultado |
|---|---|
| `flutter build web --release` | Genera un `flutter_service_worker.js` de 784 bytes que solo se da de baja a sí mismo. No guarda la aplicación para abrirla sin red |
| `sembast_web` en Chrome | Un contador guardado en IndexedDB se incrementó en tres sesiones seguidas de Chrome con el mismo perfil (1, 2, 3): los datos sobreviven a cerrar y reabrir el navegador |

## Arquitectura y datos

| # | Decisión | Por qué | Costo que se acepta |
|---|---|---|---|
| D1 | Cuatro capas, con los clientes de datos y el repositorio como paquetes en `packages/` | Cada capa tiene una responsabilidad distinta (spec, sección 3). Los paquetes separan esas responsabilidades y permiten analizar y probar cada módulo por separado; las dependencias entre paquetes se declaran en sus `pubspec` | Más estructura inicial para una app de dos pantallas: tres `pubspec` y tests en cuatro lugares. El límite entre la presentación y los clientes no lo impone el compilador (la app depende de ellos para crearlos en `main`): se mantiene en la revisión |
| D2 | Imagen del listado derivada del id que viene en la `url` de cada ítem | El listado no trae imágenes. Así no hay requests adicionales al endpoint de detalle; solo la descarga de cada imagen cuando su card entra en pantalla | Depende de la convención de URLs del repositorio de sprites de PokéAPI, que no es parte del contrato de la API. Está aislada en una función y hay placeholder si la imagen no existe |
| D7 | El repositorio traduce las fallas a tres errores propios (sin respuesta, respuesta inválida o con error, no encontrado) y los lanza como excepciones; el Cubit las convierte en estados | La interfaz no conoce `dio` ni el almacenamiento, y las firmas quedan simples (devuelven el dato o fallan) | El compilador no obliga a manejar cada error. Lo cubren los tests de los Cubits |
| D14 | Red con `dio`, en vez de `http` | Clasifica las fallas de transporte y de HTTP de forma uniforme en mobile y Web, y los timeouts se configuran en un lugar. En un producto con login, los interceptores resuelven el token sin tocar las llamadas | Es más de lo que exigen dos GET sin autenticación. `dio` no sabe con certeza si falta conexión (solo que no hubo respuesta) y no valida la estructura del modelo: eso lo hacen los parsers |
| D15 | Serialización escrita a mano, sin generación de código | Son cuatro clases chicas, y del detalle se usan seis campos con rutas anidadas; a mano se extrae solo eso y se valida en el mismo lugar | Los errores de tipeo no los ve el compilador. Se cubren con tests sobre fixtures tomados de respuestas reales. Con más modelos convendría `json_serializable` |
| D24 | Listado: un solo "Retry" que repite lo que falló con el mismo offset; después de un error de página no se reintenta solo al scrollear; un refresh sin listado visible reemplaza la primera carga en curso y los refresh repetidos se ignoran; un 404 del endpoint del listado se muestra como error del servidor | El pie no parpadea entre error y carga sin red; nunca se acumulan pedidos; el "not found" es solo del detalle (F2) | Después de un error de página el usuario tiene que tocar "Retry" aunque la red ya haya vuelto |

## Offline y caché

| # | Decisión | Por qué | Costo que se acepta |
|---|---|---|---|
| D3 | Cache-first con TTL de 24 h. Un dato vigente no usa la red; uno vencido muestra el estado de carga mientras se intenta actualizar, con timeout de 10 s | Los datos cambian muy poco y el servidor declaró 24 h de validez en la medición. Menos requests y menos datos móviles. Una sola respuesta por pedido mantiene simples el repositorio y sus tests | Un cambio en PokéAPI puede tardar hasta 24 h en verse, salvo refresh. Con un dato vencido y mala conexión, el usuario espera hasta 10 s antes de ver lo guardado. Mostrarlo de inmediato es el pendiente 3 |
| D4 | Del detalle se guardan solo los campos que se muestran | En la medición, el 93 % de la respuesta era un campo que no se usa | Mostrar un campo nuevo exige volver a pedir los detalles ya guardados. Si el campo es opcional y tiene valor por defecto, no hace falta borrar la caché |
| D5 | Persistencia con `sembast` (más `sembast_web` en el navegador) | Lo que se guarda son documentos JSON sueltos con fecha, no datos relacionales. Misma API en mobile y Web sin generar código ni configurar SQLite en wasm; tiene versión de esquema; su base en memoria permite testear la política de caché sin mocks | Es menos conocida que `drift`, que sería la elección con datos relacionales o consultas. Carga todo el archivo en memoria al abrir, aceptable para menos de 1 MB |
| D6 | En Web, el modo offline cubre los datos con la app ya cargada. El build de Flutter no trae un service worker que guarde la aplicación (ver verificaciones) y no se agrega uno propio, así que reabrir o recargar sin red no está garantizado, y las imágenes tampoco | IndexedDB resuelve la persistencia de datos, pero no guarda la aplicación ni las imágenes. Hacerlo bien requiere un service worker propio con su estrategia de actualización, que no entra en el timebox. Es independiente de que la app sea o no instalable como PWA | **Limitación frente al requisito de offline del enunciado**, que no distingue plataformas. Se declara en el README. El offline completo es el opcional P4 y, si no se llega, el primer pendiente |
| D17 | Un cambio incompatible de esquema borra toda la caché al iniciar | Es la migración más simple y segura para datos que se pueden volver a pedir | Se pierde todo lo disponible sin conexión hasta volver a visitarlo |
| D18 | Imágenes en mobile con la caché en disco de `cached_network_image`, con tope de 2.000 archivos y 30 días | El tope por defecto es menor que la cantidad de Pokémon y dejaría sin imagen ítems ya visitados | Es un directorio de caché: el sistema operativo puede vaciarlo. No es almacenamiento permanente |
| D19 | La app dice "offline" solo cuando, después de una falla sin respuesta, el sistema informa que el dispositivo no tiene ninguna red (`connectivity_plus`; `navigator.onLine` en Web). Con red, la misma falla se muestra como "Can't reach the server". El aviso de datos guardados sigue la misma regla | Martín pidió mostrar que no hay conexión. Un error sin respuesta no prueba que falte conexión (servidor caído, portal cautivo), pero la ausencia de toda red sí la informa el sistema de forma confiable | Una dependencia más, con plugin de Flutter: vive en `lib/app/`, no en los paquetes. "Hay red" no garantiza salida a Internet, por eso ese caso no dice "offline". En Web, `navigator.onLine` solo detecta la falta de red, no un portal cautivo |
| D20 | El refresh vuelve a pedir solo la primera página; las siguientes siguen la política normal | Es el comportamiento más simple de explicar y de testear, y los datos casi no cambian | Después de un refresh, las páginas siguientes pueden venir de la caché si están vigentes |
| D23 | Un 404 al actualizar un detalle guardado muestra "not found" y elimina la entrada. El dato guardado se usa como respaldo solo ante fallas de transporte, errores 5xx y respuestas inválidas | Un 404 es una respuesta definitiva del servidor sobre ese recurso, no una falla transitoria | Si la API devolviera un 404 por error, se pierde ese detalle guardado hasta volver a pedirlo |

## Navegación e interfaz

| # | Decisión | Por qué | Costo que se acepta |
|---|---|---|---|
| D8 | Rutas declaradas con `go_router` y con nombre (`goNamed`), sin generación de código. El detalle es ruta hija del listado. No se usa `Navigator.pushNamed` | `go_router` mantiene la URL, el historial del navegador y los enlaces directos. Como ruta hija, el listado queda en la pila debajo del detalle y conserva su scroll. Para dos rutas, declararlas a mano no requiere `build_runner` | Los parámetros de ruta no se chequean en compilación; el id se valida al entrar a la ruta. Que el scroll se conserve depende de esa estructura de rutas: se verifica en la entrega 2 con el botón de la app y con el historial del navegador |
| D9 | URLs con hash (`/#/pokemon/25`) | Funcionan en cualquier hosting estático sin reglas de rewrite | URLs menos limpias |
| D10 | Variante B del diseño en pantallas anchas: grilla ancha y detalle como página | Una sola estructura de navegación para todos los anchos; el layout cambia solo por el espacio disponible | Menos "de escritorio" que un layout de dos paneles |
| D11 | Solo tema oscuro, con los colores en el tema | El diseño es oscuro. Sumar el claro es agregar una paleta, sin tocar widgets | Sin tema claro en esta entrega |
| D12 | Textos fijos de la interfaz en un archivo ARB, solo en inglés | Quedan centralizados, y sumar español es agregar un archivo | Sin español en la interfaz por ahora |
| D16 | Sistema de diseño en `lib/design_system/` (tokens, tema, componentes). La regla de no escribir estilos en las pantallas se cuida en la revisión; el chequeo automático es opcional (P8) y acotado a colores | Una pantalla nueva se arma con piezas existentes y el estilo cambia en un solo lugar. Un chequeo amplio por inspección de código da falsos positivos (medidas de layout, datos remotos, código generado) y no se justifica en este plazo | Sin el chequeo, la regla depende de la revisión de cada PR |
| D22 | El spec prevalece sobre las referencias de `design/`. La actualización del diseño del 30/11/2026 (`design/CHANGELOG.md`) incorporó cinco diferencias que había: "offline" solo cuando el sistema informa que no hay red; 1, 2 o 3 columnas con texto grande según el ancho; cambio instantáneo con "reducir movimiento"; "Refresh to check again." en el vacío; y pie y aviso de refresh fallido por caso. Queda una: el estado "not found" del detalle, que el diseño no tiene, usa textos propios: "Pokémon not found", "We couldn't find that Pokémon. Head back to the Pokédex to choose another." y "Back to Pokédex" | Una sola fuente de verdad para implementar; un mismo estado "not found" cubre el 404, el id inválido y la ruta desconocida, con una salida clara al listado | La app difiere del diseño en ese punto hasta que `design/` lo agregue |
| D26 | Las fallas se modelan como un tipo sellado de la app (`LoadFailure`: offline, sin respuesta, servidor) en `lib/app/failure/`. Un único `FailureClassifier` convierte cada error del repositorio: solo una falla sin respuesta consulta `NetworkStatus` (`connectivity_plus`), y solo la ausencia de toda interfaz de red la vuelve "offline". El ícono y el color de cada caso viven en una sola extensión. Los Cubits reciben el clasificador por constructor | Los paquetes no dependen de Flutter, así que el repositorio no puede consultar la red (D19). Un solo clasificador evita repetir la regla en cada Cubit y se prueba caso por caso | Un paso asíncrono más después de cada falla: los Cubits vuelven a comprobar la generación (listado) o el cierre (detalle) después de clasificar. Si el sistema no responde, se asume que hay red: se prefiere "Can't reach the server" a decir "offline" sin pruebas |
| D27 | La card del listado reserva 150 dp para el sprite, recortado a esa área, y deja la etiqueta abajo en una `Column` con alto mínimo de 212; el diseño (`V2_Card4Col`) indica 134 dp con 24 de separación | El valor del diseño corresponde al huevo de muestra. Medidos 16 sprites reales de 96 px (ids 1 a 1025), el dibujo ocupa de la fila 2 a la 91: con 134 dp se cortarían los pies de la mayoría. Con 150 dp y el sprite subido 20 dp se ven las filas 10 a 85, donde entra casi todo; la etiqueta empieza en 158, como en el diseño | Los sprites más altos (Charizard, Dragonite, Giratina) pierden algunas filas arriba o abajo. Ningún sprite pinta sobre la etiqueta |

## Alcance y tiempo

| # | Decisión | Por qué | Costo que se acepta |
|---|---|---|---|
| D13 | Lo obligatorio incluye la calidad visual del diseño (tema, tipografías, cards, hero, estados), los estados básicos de presión, hover y foco, y las animaciones del diseño (F7: `Hero`, shimmer, presión y hover animados, header que colapsa, barras de stats), en una entrega propia después de las entregas 0 a 4 | Martín decidió que las animaciones son parte del producto, no pulido. Ir después de las entregas funcionales mantiene la prioridad de requisitos y pruebas; la entrega 6 conserva su tiempo | El obligatorio estimado pasa de 8 h a 9,5 h. Siguen fuera tres detalles finos (cross-fade del sprite al artwork, números que cuentan, rebote físico) |
| D21 | Se respeta el máximo de un día de desarrollo efectivo del enunciado, sin fijar un tope propio de horas. Las estimaciones son orientativas. Se registra el tiempo real, distinguiendo trabajo humano, ejecución automática y esperas, y la preparación se declara por separado | El enunciado no precisa horas ni qué actividades cuentan; un número propio sería arbitrario. Lo que se conserva es la prioridad del trabajo (requisitos, pruebas y documentación antes que pulido) y el registro honesto del tiempo | La interpretación de "un día" queda a la vista del evaluador, que puede considerar que la preparación también cuenta |
