# Entrega 3 — Offline y caché

**Rama:** `feat/offline-cache` · **Spec:** F3 · **Estado:** etapa 1 de 2 (paquete `pokemon_cache`). La entrega **no está completa**: falta la integración, que depende del contrato del detalle de la entrega 2.

## Etapa 1: qué se hizo

`packages/pokemon_cache/`, sin Flutter y sin depender del repositorio ni del cliente HTTP. Depende de `sembast`, `sembast_web`, `path` y `equatable`.

- **`PokemonCache`** con dos stores separados: `pages` (clave = offset) y `details` (clave = id). Operaciones: `readPage`, `writePage`, `deletePage`, `readDetail`, `writeDetail`, `deleteDetail`, `clear` y `close`.
- **`CachedPage`**: offset, ítems `{id, name}`, `hasMore` y `fetchedAt`. **`CachedDetail`**: id, `fields` y `fetchedAt`. `fetchedAt` se guarda en milisegundos y se lee en UTC.
- **El detalle se guarda como un mapa opaco** (`fields`, valores compatibles con JSON). El paquete no conoce `PokemonDetail`: no se duplica el modelo de la entrega 2 y el repositorio decide la forma de los campos.
- **Apertura por plataforma:** `PokemonCache.open(directory:)` elige la fábrica con un import condicional: archivo `pokemon_cache.db` dentro de `directory` en mobile, IndexedDB con ese nombre en Web (`directory` se ignora). `PokemonCache.openInMemory()` es para tests del repositorio (D5).
- **Versión de esquema:** `PokemonCache.schemaVersion = 1`. Si la versión guardada difiere, en cualquier sentido, se borran todas las entradas al abrir (D17). Una base nueva no borra nada.
- **Errores:** toda falla del almacenamiento sale como `PokemonCacheException`, así el repositorio puede atraparla y mostrar igual la respuesta remota. Una entrada guardada con forma inesperada se lee como ausente. Un offset negativo o un id no positivo lanzan `ArgumentError` (error de programación).
- **El paquete no aplica política:** no conoce el TTL, ni la red, ni el tamaño de página. Solo guarda y devuelve con la fecha.

## Cómo se verificó

| Verificación | Resultado |
|---|---|
| `fvm dart analyze --fatal-infos` en el paquete | Sin observaciones |
| `fvm dart test` (VM) | 30 tests: 26 con la base en memoria y 4 sobre un archivo real en un directorio temporal |
| `fvm dart test -p chrome` (dart2js y `-c dart2wasm`) | 28 tests en cada compilador: los 26 en memoria y 2 sobre IndexedDB real. Los de archivo se omiten (`@TestOn('vm')`) |
| `make check` después del rebase sobre `main` con la entrega 2 | Pasa: formato, análisis y tests (app 117, cliente 71, caché 30, repositorio 17) |
| Tests contra mutaciones | Sin el borrado por cambio de versión, o sin borrar el store de páginas, fallan tests |

Casos cubiertos: lectura de lo no guardado, ida y vuelta de páginas y detalles (incluidos una última página vacía y un id mayor a 10000), reemplazo, separación de claves (offset 40 contra id 40, también al borrar), borrado individual y total, persistencia al cerrar y reabrir (archivo e IndexedDB), un borrado que persiste, versión igual que conserva, versión que sube o baja que borra, escritura normal después del cambio, entrada malformada leída como ausente, y fallas de almacenamiento (base cerrada, valor no guardable) como `PokemonCacheException`.

`make check` corre los tests en la VM: los de IndexedDB necesitan `fvm dart test -p chrome` y no están en el comando único. Se corrieron a mano.

## Interfaz propuesta para la integración (pendiente de coordinar)

- **`main`:** en mobile, `PokemonCache.open(directory: (await getApplicationSupportDirectory()).path)`; en Web, `PokemonCache.open()`. Pasa la instancia al repositorio. Requiere `path_provider` y `pokemon_cache` en el `pubspec.yaml` raíz.
- **Repositorio:** recibe `PokemonCache` por constructor, con un reloj inyectable para el TTL. Mapea `PokemonPage` ↔ `CachedPage` y `PokemonDetail` ↔ `CachedDetail.fields`. El mapeo del detalle se escribe cuando se cierre el contrato de la entrega 2. Si cambia la forma de `fields` en forma incompatible, se sube `schemaVersion`.
- **Quién abre la base (aprobado por Martín el 30/11/2026):** la sección 3 del spec decía que `main` abre la base y los paquetes la reciben ya abierta. Ahora `main` solo decide el directorio y el paquete abre la base, para que la versión de esquema y su migración vivan en un solo lugar y `main` no pueda abrirla sin ellas. Se actualizó la sección 3 del spec y se registró como D25.

## Pendiente de la entrega 3 (etapa 2, después de la entrega 2)

- Cache-first con TTL de 24 h y timeout de red de 10 s en `PokemonRepository`; refresh que fuerza la red para la primera página.
- Respaldo con el dato vencido ante transporte, 5xx y respuesta inválida, con la señal de "dato guardado" hacia los Cubits.
- Respuesta remota válida aunque falle la escritura (`PokemonCacheException` atrapada).
- 404 del detalle con precedencia: lanza "no encontrado" y llama a `deleteDetail`.
- Servicio de estado de red en `lib/app/` (`connectivity_plus`), consultado solo después de una falla sin respuesta, y los mensajes "offline" y "Showing saved data" en ambos Cubits.
- Caché de imágenes mobile de `cached_network_image` con 2.000 archivos y 30 días.
- Tests del repositorio (sección 7, prioridad 1) y de los Cubits (prioridades 2 y 3).

## Esfuerzo real

| Tipo | Tiempo |
|---|---|
| Ejecución automática del agente (etapa 1) | Unos 5 minutos de reloj (17:26 a 17:31 del 30/11/2026), sin contar la lectura previa del spec |
| Trabajo humano (revisión) | A completar por Martín |
| Esperas | A completar |
