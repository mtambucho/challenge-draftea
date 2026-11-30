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

## Offline y caché

| # | Decisión | Por qué | Costo que se acepta |
|---|---|---|---|
| D3 | Cache-first con TTL de 24 h. Un dato vigente no usa la red; uno vencido muestra el estado de carga mientras se intenta actualizar, con timeout de 10 s | Los datos cambian muy poco y el servidor declaró 24 h de validez en la medición. Menos requests y menos datos móviles. Una sola respuesta por pedido mantiene simples el repositorio y sus tests | Un cambio en PokéAPI puede tardar hasta 24 h en verse, salvo refresh. Con un dato vencido y mala conexión, el usuario espera hasta 10 s antes de ver lo guardado. Mostrarlo de inmediato es el pendiente 3 |
| D4 | Del detalle se guardan solo los campos que se muestran | En la medición, el 93 % de la respuesta era un campo que no se usa | Mostrar un campo nuevo exige volver a pedir los detalles ya guardados. Si el campo es opcional y tiene valor por defecto, no hace falta borrar la caché |
| D5 | Persistencia con `sembast` (más `sembast_web` en el navegador) | Lo que se guarda son documentos JSON sueltos con fecha, no datos relacionales. Misma API en mobile y Web sin generar código ni configurar SQLite en wasm; tiene versión de esquema; su base en memoria permite testear la política de caché sin mocks | Es menos conocida que `drift`, que sería la elección con datos relacionales o consultas. Carga todo el archivo en memoria al abrir, aceptable para menos de 1 MB |
| D6 | En Web, el modo offline cubre los datos con la app ya cargada. El build de Flutter no trae un service worker que guarde la aplicación (ver verificaciones) y no se agrega uno propio, así que reabrir o recargar sin red no está garantizado, y las imágenes tampoco | IndexedDB resuelve la persistencia de datos, pero no guarda la aplicación ni las imágenes. Hacerlo bien requiere un service worker propio con su estrategia de actualización, que no entra en el timebox. Es independiente de que la app sea o no instalable como PWA | **Limitación frente al requisito de offline del enunciado**, que no distingue plataformas. Se declara en el README. El offline completo es el opcional P4 y, si no se llega, el primer pendiente |
| D17 | Un cambio incompatible de esquema borra toda la caché al iniciar | Es la migración más simple y segura para datos que se pueden volver a pedir | Se pierde todo lo disponible sin conexión hasta volver a visitarlo |
| D18 | Imágenes en mobile con la caché en disco de `cached_network_image`, con tope de 2.000 archivos y 30 días | El tope por defecto es menor que la cantidad de Pokémon y dejaría sin imagen ítems ya visitados | Es un directorio de caché: el sistema operativo puede vaciarlo. No es almacenamiento permanente |
| D19 | La app nunca afirma "Offline". Distingue "no hubo respuesta" de "el servidor respondió con error", y el aviso de datos guardados dice "couldn't update" | Un error remoto no implica falta de conexión, y no hay forma confiable de saberlo desde la app | Los textos cambian respecto del diseño, que decía "Offline — showing saved data" |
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
| D22 | El spec prevalece sobre las referencias de `design/`. Tres diferencias de comportamiento: los textos no afirman "Offline" (D19); con texto grande la grilla pasa a 1, 2 o 3 columnas según el ancho, en vez de siempre 1; con "reducir movimiento", cualquier animación que se agregue pasa a un cambio instantáneo, sin el fade de 150 ms | Una sola fuente de verdad para implementar. Una columna en una pantalla ancha desperdicia espacio; "instantáneo" es más simple de implementar y de verificar | La app difiere del diseño en esos tres puntos |

## Alcance y tiempo

| # | Decisión | Por qué | Costo que se acepta |
|---|---|---|---|
| D13 | Lo obligatorio incluye la calidad visual del diseño (tema, tipografías, cards, hero, estados) y los estados básicos de presión, hover y foco. Las animaciones son pulido opcional, con la transición `Hero` y el shimmer como primeros objetivos | El enunciado pide priorizar un alcance chico bien resuelto. Ninguna animación tiene prioridad sobre requisitos funcionales, pruebas, README o QA | Si no queda tiempo, la app se entrega con transiciones estándar y skeletons estáticos, y las animaciones del diseño van a pendientes |
| D21 | Se respeta el máximo de un día de desarrollo efectivo del enunciado, sin fijar un tope propio de horas. Las estimaciones son orientativas. Se registra el tiempo real, distinguiendo trabajo humano, ejecución automática y esperas, y la preparación se declara por separado | El enunciado no precisa horas ni qué actividades cuentan; un número propio sería arbitrario. Lo que se conserva es la prioridad del trabajo (requisitos, pruebas y documentación antes que pulido) y el registro honesto del tiempo | La interpretación de "un día" queda a la vista del evaluador, que puede considerar que la preparación también cuenta |
