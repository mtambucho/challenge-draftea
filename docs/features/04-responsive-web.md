# Entrega 4 — Responsive, Web y accesibilidad

**Rama:** `feat/responsive-web` · **Spec:** F4 (incluida mobile web) y F6.

## Qué se hizo

- **Detalle por ancho** (`PokemonDetailLayout`): menos de 600 dp, apilado y un solo scroll, como antes. Desde 600 dp, hero a la izquierda (44 % del ancho, hasta 460 dp) y hoja con scroll propio a la derecha; la hoja monta 32 dp sobre el hero con el borde redondeado, como en `V2_DetailLandscape`. Desde 840 dp, el mismo layout centrado y limitado a 1120 dp (D29). Depende solo del ancho que da `LayoutBuilder`.
- **Hero lateral** (`PokemonDetailSideHero`): degradé a 160°, número gigante abajo a la izquierda y artwork centrado. El artwork se achica con `FittedBox` y nunca se agranda, así que una ventana baja no corta la imagen ni el aviso "Artwork unavailable".
- **Scroll al rotar o redimensionar:** el mismo scroll se conserva con una `GlobalKey` al cruzar 600 dp, incluso durante un gesto o la inercia. Conserva además su `PageStorageKey`.
- **Aviso de datos guardados:** apilado, sigue a la derecha del botón de volver. Lado a lado, va arriba de la hoja, fuera del scroll: queda visible y no tapa contenido (D29).
- **Skeleton de carga** con el mismo layout por ancho. El botón de volver vive fuera del layout responsive y conserva el foco al llegar los datos, al fallar la carga y al cruzar 600 dp.
- **Scrollbar siempre visible en Web de escritorio** (`V2_WebStates`: 6 dp, #8E8DAB, 10 dp con hover), en el tema. Flutter la construye solo en plataformas de escritorio; en un teléfono no aparece.
- **Anillo de foco en los botones de solo ícono** (volver y refresh), en el tema: 3 dp lima. Antes, con Tab, el de volver no cambiaba nada a la vista y el de refresh apenas se aclaraba.

Revisado sin cambios: la orientación no está bloqueada (`Info.plist` con vertical y horizontal; Android sin `screenOrientation`; `manifest.json` sin `orientation`). Los botones de ícono tienen nombre accesible, objetivos de 48 dp, e imágenes y marcas de agua en `ExcludeSemantics`. La grilla, el `SafeArea`, la card con foco y Enter/Espacio, y los sprites decodificados a su tamaño estaban de antes.

## Cómo se verificó

| Verificación | Resultado |
|---|---|
| `make check` | Pasa. App 218 (antes 197), cliente 71, caché 33, repositorio 53: 375 |
| Tests de layout | Apilado a 599 dp; lado a lado a 600×900 y 844×390; centrado a 1440 (hero en x = 160, hoja hasta 1280); skeleton por ancho |
| Texto al 200 % | Sin desbordes en carga y con datos (con aviso) a 390×844, 600×900, 844×390 y 1440×900, scrolleando hasta el final |
| Scroll al cruzar anchos | 390 → 844 → 1200 → 390 conserva el desplazamiento. Sin la `PageStorageKey`, el test falla (200 contra 0) |
| Guías de Flutter | `androidTapTargetGuideline`, `iOSTapTargetGuideline` y `labeledTapTargetGuideline` pasan en el listado y en el detalle (apilado y lado a lado). Sin el tooltip del botón de volver, falla |
| Scrollbar | Test en escritorio: pintada, #8E8DAB, 6 dp, sin desvanecerse. Sin `thumbVisibility`, falla |
| Foco | Tab al botón de volver muestra el anillo. Se conserva al pasar de carga a datos. Recorrido listado → detalle → listado solo con teclado, con el router real |
| Chrome headless, release, API real, 1440×900 | Tab llega a las cards con anillo lima; Enter y Espacio abren el detalle; Tab + Enter vuelve. Volver con Tab + Enter: ver el riesgo abierto en "Qué no se verificó". Hover: borde y tinte. Scrollbar visible en reposo |
| Detalle en Chrome | 390, 599, 600, 839, 840, 1120, 1440, 1920 y 844×390. A 900×500 y 1440×500, después de scrollear a 390, queda scrolleado |
| Mobile web (**emulación**, no teléfono) | Chrome headless con viewport táctil de Pixel 7 (412×915, DPR 2,625), user agent de Android y `navigator.platform` "Linux armv8l". Sin scrollbar; el refresh (48×48) pide la página 0 y muestra el spinner; tocar una card abre el detalle; volver con el botón de la app y con atrás del navegador; en horizontal (915×412), 5 columnas y detalle lado a lado |
| Contraste (cálculo WCAG propio sobre `tokens.json`, no herramienta externa) | Texto principal sobre fondo 17,85:1; secundario 8,70:1 (7,46 sobre surface2); terciario sobre surface2 5,24; pills de tipo de 4,58 (Dragon, texto blanco) a 13,72. Los 18 coinciden con lo declarado |

Capturas en `build/qa/` (ignorado por git).

### Correcciones durante la revisión del PR

- Scroll primario explícito en ambos layouts: PageDown y las flechas permiten recorrer el detalle con el foco en volver también en escritorio.
- Volver permanece montado entre carga, datos y error, y al redimensionar. Los tests de cambio de ancho y carga fallida reproducían la pérdida de foco antes de la corrección.
- Rotar durante un gesto ya no restaura cero: se conserva el scroll montado. El test reproduce un desplazamiento de 200 dp durante un arrastre y cruza el breakpoint antes de soltarlo.
- El test de skeleton ahora comprueba la posición relativa del hero y la hoja, además de la ausencia de excepciones.

Estas verificaciones automáticas no reemplazan el QA manual pendiente de la sección siguiente.

## Qué no se verificó (QA manual de Martín)

1. **Contraste con herramienta externa** (por ejemplo WebAIM Contrast Checker): #F4F3FF sobre #0B0B12, #ABAAC8 sobre #0B0B12 y #FFFFFF sobre #7458FF (Dragon, el par más bajo).
2. **Mobile web en un Android real** (Chrome): listado, refresh con el botón, detalle, volver con el botón y con el gesto del sistema, y horizontal. Además, que las barras del navegador, al aparecer o esconderse durante el scroll, no tapen nada (la emulación no lo reproduce).
3. **TalkBack y VoiceOver:** una card ("Bulbasaur, number 1"), el botón "Back to Pokédex", el detalle completo; que el artwork, el número gigante y las marcas de agua no se lean.
4. **Landscape en iOS y Android nativos:** detalle lado a lado, notch y barras, y rotar con el detalle scrolleado.
5. **Texto al 200 % del sistema** en un dispositivo, en vertical y horizontal.
6. **Aviso de datos guardados en horizontal** con datos reales (offline o vencidos): arriba de la hoja.
7. **Mouse real:** que la scrollbar se ensanche a 10 dp con hover.

**Riesgo abierto:** en Chrome headless, volver con Tab + Enter falló en 2 de 22 corridas, antes de las correcciones de la revisión. Las dos fueron en una misma corrida y no se encontró la causa; las 19 corridas siguientes volvieron. Con las correcciones aplicadas se repitió: 13 de 13 volvieron (8 abriendo con teclado, 5 con mouse). Sigue sin causa conocida para aquellas dos; conviene repetirlo en el QA manual de teclado.

## Fuera de esta entrega

- Animaciones (entrega 5), README y QA completo (entrega 6). La variante A de escritorio (D10).
- La estructura de `packages/`, sin cambios.

## Esfuerzo real

| Tipo | Tiempo |
|---|---|
| Ejecución automática del agente | Inicio: 2026-11-30 22:21:42 -03 (`date`, al crear la rama). Fin: 22:57:22 -03 (`date`, tras `make check` y esta nota) |
| Trabajo humano (dirección y revisión) | A completar por Martín |
| Esperas | Cuatro builds web de unos 25 s cada una y las corridas de Chrome, incluidas en el tiempo anterior |
