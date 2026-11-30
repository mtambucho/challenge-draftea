# Pokédex — challenge técnico de Draftea

## Qué es

Una Pokédex en Flutter (iOS, Android y Web) contra PokéAPI: listado paginado, detalle y datos visitados disponibles sin conexión. Es un challenge de selección con un máximo de un día de desarrollo efectivo: primero requisitos, pruebas y documentación; el pulido, con el tiempo disponible.

- Qué se construye: [docs/spec.md](docs/spec.md). **Es el contrato.** Si difiere de `design/`, gana el spec.
- Por qué: [docs/decisiones.md](docs/decisiones.md).
- Diseño: [design/README.md](design/README.md) y [design/tokens.json](design/tokens.json).

## Regla de trabajo

**Nada se commitea sin la aprobación de Martín, y nada entra a `main` sin que él haga el merge.** El flujo completo está en el skill `sdd`. Nunca `git push` a `main` ni `gh pr merge`.

Código y commits en inglés. Documentación en español. Textos de la interfaz en inglés. Commits sin línea de co-autoría.

## Stack

- Flutter fijado con FVM (`.fvmrc`): todo comando va con `fvm flutter` o `fvm dart`.
- Material se importa de `package:material_ui/material_ui.dart`, no de `package:flutter/material.dart`.
- Estado: `flutter_bloc`, solo Cubit. Navegación: `go_router` sin generación de código.
- Red: `dio`. Persistencia: `sembast` (`sembast_web` en el navegador). Imágenes: `cached_network_image`.
- Sin generación de código, salvo las localizaciones (`gen-l10n`).

## Estructura y capas

```
lib/
  app/              arranque, router, inyección
  design_system/    tokens, tema y componentes reutilizables
  l10n/             textos (ARB)
  pokedex/          cubit/ · view/     (listado)
  pokemon_detail/   cubit/ · view/
packages/
  pokemon_api_client/   HTTP y validación de respuestas
  pokemon_cache/        almacenamiento local
  pokemon_repository/   modelos de dominio, caché contra red, TTL
```

Dependencias en un solo sentido: vista → Cubit → repositorio → clientes.

- Una vista no llama al repositorio ni a los clientes; un Cubit no conoce `dio` ni `sembast`.
- `main` es el único lugar de `lib/` que crea los clientes.
- Los paquetes no dependen de Flutter.
- El repositorio lanza solo sus propios errores; el Cubit los convierte en estados.
- `design_system/` no importa ninguna feature.

## Convenciones

**Cubit**

- Estados inmutables con `Equatable`; `sealed class` cuando cada estado lleva datos distintos.
- Page/View: la Page provee el Cubit y la View lo consume.
- **Excepción:** el Cubit del listado se crea una sola vez por encima del router, para que el listado conserve sus ítems al navegar (spec, F2). Su Page consume esa instancia; no crea otra.
- Los Cubits emiten estados, nunca textos.
- El estado efímero de interfaz (scroll, foco, hover, animaciones) queda en el widget.

**Tests**

- `group` por clase y por método; el nombre del test describe el comportamiento.
- Mocks con `mocktail`, privados al archivo (`_MockX`). Cubits con `blocTest`.
- Parsers contra fixtures tomados de respuestas reales.
- Widgets con el helper `pumpApp` y Cubits simulados.

## Comandos

- `make check` — formato, análisis y tests de la app y de cada paquete. Tiene que pasar antes de proponer un commit.
- `make run-web` / `make run` — la app en Chrome o en el dispositivo conectado.
- `make l10n` — regenera las localizaciones desde el ARB.

## Skills

- `sdd` — el flujo de cada entrega y sus puertas de aprobación.
- `crear-feature` — checklist para cualquier pantalla o widget.
- `pokeapi` — lo verificado de la API; leer antes de tocar la capa de datos.
- `pr-review` — checklist para revisar un PR contra el spec.
