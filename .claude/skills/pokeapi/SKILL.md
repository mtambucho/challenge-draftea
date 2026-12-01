---
name: pokeapi
description: What was verified about PokéAPI v2 for this project: endpoints, response shape, images and known traps.
when_to_use: Use before writing or changing the API client, the parsers, the models, the repository or the test fixtures.
---

# PokéAPI in this project

Base: `https://pokeapi.co/api/v2/`. GET only, no authentication. **Two** endpoints are used and no others.

The size and header values are observations from 2026-11-30 (see `docs/decisions.md`), not guarantees of the API.

## List

`GET /pokemon?limit=40&offset={n}`

```json
{ "count": 1351, "next": "…?offset=40&limit=40", "previous": null,
  "results": [ { "name": "bulbasaur", "url": "https://pokeapi.co/api/v2/pokemon/1/" } ] }
```

- **It has no id or image.** The id is extracted from the last segment of `url`.
- **The id is not the position.** They are consecutive up to 1025 and then jump to 10001 and onward (alternate forms). Never compute the id as `offset + index + 1`.
- **End of the list:** `next == null`. An offset past the end returns `results: []`.
- The page size is fixed at 40: it is the cache key. Changing it is a incompatible schema change.

## Detail

`GET /pokemon/{id}/`

- The observed response weighed about 350 KB, almost all in `moves`. **Only these fields are extracted and saved:**

| Data | Path in the JSON |
|---|---|
| id, name | `id`, `name` |
| Height, weight | `height` (decimeters), `weight` (hectograms) |
| Types | `types[].type.name`, ordered by `types[].slot` |
| Stats | `stats[].stat.name` and `stats[].base_stat` |
| Abilities | `abilities[].ability.name` and `abilities[].is_hidden` |
| Artwork | `sprites.other["official-artwork"].front_default`, may be `null` |
| Animated model | `sprites.versions["generation-ix"]["scarlet-violet"].front_default`, else `["legends-za"]`; WebP, 1 to 3 MB; may be `null` or missing, never a reason to reject the response (D41) |

- A nonexistent id answers **404**. It is "not found", not a network error.
- Height in meters = `height / 10`. Weight in kilograms = `weight / 10`.

## Images

- **List image** (SVG illustration, 15 to 60 KB; 1,012 of the 1,351 ids have one):
  `https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/other/dream-world/{id}.svg`
- **List fallback** (official artwork, 475 px, about 120 KB; 1,347 of 1,351):
  `https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/other/official-artwork/{id}.png`
- **Detail image:** the animated model (WebP, 1 to 3 MB, URL in the detail response) when there is a network and "reduce motion" is off, kept in memory only; otherwise the same still image as the list card (D41). The official artwork URL of the response is the last still fallback.
- Each list URL is built in **a single function** (`listImageUrlFor`, `listFallbackImageUrlFor`). It is a convention of the sprites repository, not part of the API contract.
- An image may not exist (mostly for ids above 10000): there is always a placeholder.
- In the list, the artwork is requested only when the SVG fails (D40).

## Forbidden

- Requesting the detail of each item to build the list. It is what the brief asks to avoid.
- Preloading pages or details the user did not request.
- Using other endpoints (`pokemon-species`, `type`, the GraphQL beta).
- Saving the raw detail response.

## Validation

`dio` classifies transport and HTTP failures, but does not validate the structure. Each parser:

- checks types and required fields, and throws a format error if they do not match;
- treats fields that may be missing (artwork) as optional;
- is tested against fixtures in `test/fixtures/` taken from real responses and trimmed.

## Errors the rest of the app sees

The repository translates everything into three cases (spec, F3):

| Case | Origin |
|---|---|
| No response | Connection error or timeout |
| Error or invalid response | HTTP 5xx, other codes, or JSON that fails validation |
| Not found | HTTP 404 on the detail |

"No response" does not mean "offline": the app says "offline" only if, after that failure, the system reports that there is no network at all (D19).
