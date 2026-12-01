# Fixtures de PokéAPI

Los cuatro `pokemon_detail_*.json` se obtuvieron el 30/11/2026 con `curl -fsSL https://pokeapi.co/api/v2/pokemon/{id}/` y se recortaron sin cambiar los valores:

- `one_type`: id 25 (Pikachu).
- `two_types`: id 6 (Charizard).
- `no_artwork`: id 10264 (Koraidon Limited Build); `front_default` era `null` en la respuesta real.
- `invalid`: respuesta recortada del id 25, quitando la clave obligatoria `stats`.

Se conservaron solo `id`, `name`, `height`, `weight`, los nombres y slots de tipos, los nombres y valores base de stats, los nombres y flags `is_hidden` de habilidades, `sprites.other["official-artwork"].front_default` y, desde el 01/12/2026 (mismas respuestas reales, mismos ids), `sprites.versions["generation-ix"]` con `scarlet-violet` y `legends-za`, solo `front_default`: en el id 10264 `legends-za` es `null`. Se descartaron `moves`, `game_indices` y los demás campos. Los tests invierten tipos y stats en memoria para comprobar el orden sin adulterar los fixtures originales.
