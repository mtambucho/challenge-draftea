---
name: crear-feature
description: Checklist para crear o modificar cualquier pantalla, widget o componente de la Pokédex.
when_to_use: Usar siempre que se cree o cambie algo visible: una pantalla, una card, un estado, un componente del sistema de diseño.
---

# Crear una feature

Cada ítem que se omite es un defecto, no una sugerencia.

## 0. Antes de empezar

1. Leer la feature en [docs/spec.md](../../../docs/spec.md). El spec prevalece sobre `design/`.
2. Abrir el frame correspondiente en `design/source/` (la tabla de `design/README.md` dice cuál es). Es la referencia de layout y medidas.
3. Material se importa de `package:material_ui/material_ui.dart`.

## 1. Estructura

```
lib/<feature>/
  <feature>.dart        barrel
  cubit/                <feature>_cubit.dart · <feature>_state.dart
  view/                 <feature>_page.dart · <feature>_view.dart · widgets/
```

- **Page:** provee el Cubit. Sin layout.
  - **Excepción: el listado.** Su Cubit se crea una sola vez por encima del router (spec, F2), para conservar los ítems al navegar. La Page del listado consume esa instancia y nunca crea otra con `BlocProvider(create: …)`.
- **View:** consume el estado y compone widgets.
- Un widget que sirve a más de una pantalla va a `lib/design_system/`.

## 2. Estilos: del sistema de diseño

| Valor | De dónde sale |
|---|---|
| Color | El tema: `Theme.of(context).colorScheme` o `context.palette` |
| Texto | `Theme.of(context).textTheme`; en el widget solo `copyWith(color: …)` |
| Espaciado, radio | `AppSpacing`, `AppRadius` |
| Duración y curva | `AppMotion` |
| Ancho de quiebre | `AppBreakpoints` |
| Medida propia de un layout (alto del hero, proporción de la card) | Constante con nombre en el archivo del widget |

Si falta un token, se agrega al sistema de diseño tomándolo de `design/tokens.json`. No se escribe el valor en la pantalla.

## 3. Textos

- Los textos fijos van en `lib/l10n/arb/app_en.arb` y se leen con `context.l10n`.
- Los datos remotos (nombres, tipos, habilidades) se muestran con formato y no van al ARB.
- Un Cubit no devuelve textos: emite un estado o un tipo de error y la vista lo traduce.
- La app dice "offline" solo cuando, después de una falla sin respuesta, el sistema informa que no hay ninguna red; si no, "Can't reach the server" (spec, F3; D19).

## 4. Estados

Cada vista implementa los estados que el spec define para su feature, ni más ni menos. Los habituales:

- cargando, con skeleton;
- error **recuperable** (sin respuesta, o respuesta con error o inválida): el mensaje que corresponde al tipo de falla y un reintento;
- recurso **inexistente** (404 en el detalle): "not found" con un enlace al listado y **sin** reintento, porque reintentar no cambia el resultado (spec, F2);
- vacío, solo donde aplica: el listado lo tiene, el detalle no;
- datos, y datos guardados que no se pudieron actualizar (aviso no bloqueante).

Ante la duda, manda la lista de estados de la feature en el spec.

Usar los componentes de estado del sistema de diseño.

## 5. Responsive

- El layout depende del **ancho disponible** (`LayoutBuilder` o `MediaQuery.sizeOf`). Nunca de la orientación.
- Las columnas y el layout del detalle son los de las tablas de F4 del spec.
- Todo contenido scrollea; nada tiene alto fijo que corte texto.
- `SafeArea` en los bordes de pantalla.

## 6. Accesibilidad

- Imagen informativa con `semanticLabel`; decorativa con `excludeFromSemantics: true`.
- Marcas de agua y números gigantes, dentro de `ExcludeSemantics`.
- Todo lo que se toca es un `InkWell` o un botón, nunca un `GestureDetector` suelto: tiene que recibir foco y activarse con Enter o Espacio.
- Objetivo táctil de 48 × 48 dp como mínimo.
- Botones de solo ícono, con `tooltip`.
- El foco siempre se ve.
- Probar con texto al 200 %.

## 7. Rendimiento

- Listas y grillas con constructores perezosos (`SliverGrid`, `builder`).
- `const` donde se pueda.
- Sin blur, sin sombras grandes.
- Imágenes: en mobile se decodifican al tamaño en que se muestran; en Web ese ajuste no aplica, así que el listado usa solo el sprite chico.
- Una animación solo cambia posición, escala u opacidad, y no corre si `MediaQuery.disableAnimationsOf(context)` es verdadero.

## 8. Tests

| Si la feature… | Test mínimo |
|---|---|
| agrega o cambia un Cubit | `blocTest` por cada camino: éxito, error, vacío y las carreras que describe el spec |
| agrega una vista con estados | un widget test por estado, y que el reintento llame al Cubit |
| cambia el layout por ancho | cantidad de columnas o layout en cada ancho |
| arregla un bug | un test que fallaba antes del arreglo |

## 9. Antes de proponer el commit

- [ ] ¿Algún color, tamaño de texto, espaciado o duración escrito a mano en una pantalla?
- [ ] ¿Algún texto fijo fuera del ARB?
- [ ] ¿Están resueltos los estados que el spec define para esta feature?
- [ ] ¿Se puede usar con teclado y con lector de pantalla?
- [ ] ¿Funciona en los cuatro anchos y con texto al 200 %?
- [ ] ¿`make check` pasa?
