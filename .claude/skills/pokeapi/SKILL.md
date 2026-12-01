---
name: pokeapi
description: Lo verificado de PokéAPI v2 para este proyecto: endpoints, forma de las respuestas, imágenes y trampas conocidas.
when_to_use: Usar antes de escribir o modificar el cliente de la API, los parsers, los modelos, el repositorio o los fixtures de test.
---

# PokéAPI en este proyecto

Base: `https://pokeapi.co/api/v2/`. Solo GET, sin autenticación. Se usan **dos** endpoints y ninguno más.

Los valores de tamaño y headers son observaciones del 30/11/2026 (ver `docs/decisiones.md`), no garantías de la API.

## Listado

`GET /pokemon?limit=40&offset={n}`

```json
{ "count": 1351, "next": "…?offset=40&limit=40", "previous": null,
  "results": [ { "name": "bulbasaur", "url": "https://pokeapi.co/api/v2/pokemon/1/" } ] }
```

- **No trae id ni imagen.** El id se extrae del último segmento de `url`.
- **El id no es la posición.** Son consecutivos hasta 1025 y después saltan a 10001 y siguientes (formas alternativas). Nunca calcular el id como `offset + índice + 1`.
- **Fin del listado:** `next == null`. Un offset más allá del final devuelve `results: []`.
- El tamaño de página es fijo, 40: es la clave de la caché. Cambiarlo es un cambio incompatible de esquema.

## Detalle

`GET /pokemon/{id}/`

- La respuesta observada pesó unos 350 KB, casi todo en `moves`. **Se extraen y se guardan solo estos campos:**

| Dato | Ruta en el JSON |
|---|---|
| id, nombre | `id`, `name` |
| Altura, peso | `height` (decímetros), `weight` (hectogramos) |
| Tipos | `types[].type.name`, ordenados por `types[].slot` |
| Stats | `stats[].stat.name` y `stats[].base_stat` |
| Habilidades | `abilities[].ability.name` y `abilities[].is_hidden` |
| Artwork | `sprites.other["official-artwork"].front_default`, puede ser `null` |

- Un id inexistente responde **404**. Es "no encontrado", no un error de red.
- Altura en metros = `height / 10`. Peso en kilos = `weight / 10`.

## Imágenes

- **Sprite del listado** (96 px, pixel-art, unos cientos de bytes):
  `https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/{id}.png`
- **Artwork del detalle** (475 px, unos 100 KB): la URL viene en la respuesta del detalle.
- La URL del sprite se arma en **una sola función**. Es una convención del repositorio de sprites, no parte del contrato de la API.
- Una imagen puede no existir (sobre todo en ids mayores a 10000): siempre hay placeholder.
- El artwork se pide solo en el detalle. Nunca en el listado.

## Prohibido

- Pedir el detalle de cada ítem para armar el listado. Es lo que el enunciado pide evitar.
- Precargar páginas o detalles que el usuario no pidió.
- Usar otros endpoints (`pokemon-species`, `type`, el GraphQL beta).
- Guardar la respuesta cruda del detalle.

## Validación

`dio` clasifica fallas de transporte y de HTTP, pero no valida la estructura. Cada parser:

- comprueba tipos y campos obligatorios, y lanza un error de formato si no coinciden;
- trata como opcionales los campos que pueden faltar (artwork);
- se testea contra fixtures de `test/fixtures/` tomados de respuestas reales y recortados.

## Errores que ve el resto de la app

El repositorio traduce todo a tres casos (spec, F3):

| Caso | Origen |
|---|---|
| Sin respuesta | Error de conexión o timeout |
| Respuesta con error o inválida | HTTP 5xx, otros códigos, o JSON que no pasa la validación |
| No encontrado | HTTP 404 en el detalle |

"Sin respuesta" no equivale a "sin conexión": la app dice "offline" solo si, después de esa falla, el sistema informa que no hay ninguna red (D19).
