# Correcciones de la revisión de arquitectura

**Rama:** `fix/review-hardening` · **Spec:** F2 y F3, sin cambio de alcance.

Salen de una revisión completa del código hecha el 1/12/2026, con el criterio de un evaluador exigente. Dos hallazgos se corrigen acá; el resto queda como pendiente.

## Qué se hizo

- **Errores imprevistos (D34):** los Cubits del listado y del detalle atrapan también lo que no es `PokemonRepositoryException`. Emiten el estado de error con "Retry" y lo informan con `addError`. `AppBlocObserver` (`lib/app/`) lo registra en el log; `main` lo instala.
- **Parser del detalle menos estricto (D35):** acepta habilidades vacías y ya no rechaza slots repetidos (un tipo repetido se muestra una vez) ni URLs de artwork sin `http`. Sin habilidades, el detalle no muestra esa sección.

## Cómo se verificó

| Verificación | Resultado |
|---|---|
| `make check` | Pasa. App 272 (antes 267, con el PR #10 ya integrado), cliente 71, caché 33, repositorio 53: 429 |
| Tests nuevos | Error imprevisto en la primera carga, en la página siguiente, en el refresh y en el detalle (estado de error y `addError`); detalle sin habilidades en el parser y en la vista; tipo repetido y URL de artwork sin validar en el parser |
| Tests quitados | Tres rechazos del parser (habilidades vacías, slot repetido, URL inválida) |

## Qué no se verificó

- No se comprobó contra la API si existe algún Pokémon sin habilidades: el cambio es preventivo.
- No se probó en un dispositivo ni en el navegador: no cambia nada visible salvo el caso sin habilidades.

## Lo que se probó y se descartó

Se quitó el orden de escrituras del repositorio (`_lastRequest`, `_lastStore`) por considerarlo excesivo para datos que casi no cambian. Una segunda revisión mostró que eso reabre dos carreras contra F3: una carga reemplazada por un refresh puede guardar la página vieja como vigente por 24 h, y un detalle borrado por un 404 puede volver. Se revirtió: el orden de escrituras queda como en la entrega 3.

## Fuera de esta entrega

- Mostrar el dato guardado al instante cuando está vencido y actualizar por detrás (pendiente 3, D3): cambia el contrato del repositorio y el spec.
- Cancelar el pedido HTTP cuando vence el timeout del repositorio.
- CI y un test de integración de punta a punta.

## Esfuerzo real

| Tipo | Tiempo |
|---|---|
| Ejecución automática del agente | 1/12/2026, de 10:46 a 10:55 y de 11:20 a 11:02 -03 (`date`), incluidas las correcciones de las dos revisiones del PR y seis corridas de `make check` |
| Trabajo humano (dirección y revisión) | A completar por Martín |
