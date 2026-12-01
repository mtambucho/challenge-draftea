# Correcciones de la revisión de arquitectura

**Rama:** `fix/review-hardening` · **Spec:** F2 y F3, sin cambio de alcance.

Salen de una revisión completa del código hecha el 1/12/2026, con el criterio de un evaluador exigente. Tres hallazgos se corrigen acá; el resto queda como pendiente.

## Qué se hizo

- **Errores imprevistos (D34):** los Cubits del listado y del detalle atrapan también lo que no es `PokemonRepositoryException`. Emiten el estado de error con "Retry" y lo informan con `addError`. `AppBlocObserver` (`lib/app/`) lo registra en el log; `main` lo instala.
- **Parser del detalle menos estricto (D35):** acepta habilidades vacías y ya no rechaza slots repetidos (un tipo repetido se muestra una vez) ni URLs de artwork sin `http`. Sin habilidades, el detalle no muestra esa sección.
- **Sin orden de escrituras en el repositorio (D36):** se quitaron `_lastRequest` y `_lastStore`, y sus dos tests.

## Cómo se verificó

| Verificación | Resultado |
|---|---|
| `make check` | Pasa. App 267 (antes 262), cliente 71, caché 33, repositorio 51 (antes 53): 422 |
| Tests nuevos | Error imprevisto en la primera carga, en la página siguiente, en el refresh y en el detalle (estado de error y `addError`); detalle sin habilidades en el parser y en la vista; tipo repetido y URL de artwork sin validar en el parser |
| Tests quitados | Tres rechazos del parser (habilidades vacías, slot repetido, URL inválida) y las dos carreras de escritura del repositorio |

## Qué no se verificó

- No se comprobó contra la API si existe algún Pokémon sin habilidades: el cambio es preventivo.
- No se probó en un dispositivo ni en el navegador: no cambia nada visible salvo el caso sin habilidades.

## Fuera de esta entrega

- Mostrar el dato guardado al instante cuando está vencido y actualizar por detrás (pendiente 3, D3): cambia el contrato del repositorio y el spec.
- Cancelar el pedido HTTP cuando vence el timeout del repositorio.
- CI y un test de integración de punta a punta.

## Esfuerzo real

| Tipo | Tiempo |
|---|---|
| Ejecución automática del agente | 1/12/2026, de 10:46 a 10:55 -03 (`date`), incluidas las correcciones de la revisión del PR y cinco corridas de `make check` |
| Trabajo humano (dirección y revisión) | A completar por Martín |
