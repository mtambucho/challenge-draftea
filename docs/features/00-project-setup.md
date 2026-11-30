# Entrega 0 — Proyecto y sistema de diseño

**Rama:** `chore/project-setup` · **Spec:** sección 6, entrega 0; F5.

## Qué se hizo

- Proyecto Flutter para Android, iOS y Web, con Flutter 3.50.1 fijado en `.fvmrc`. Id de la app: `com.mtambucho.pokedex`.
- Tres paquetes Dart en `packages/` (`pokemon_api_client`, `pokemon_cache`, `pokemon_repository`), por ahora vacíos: solo `pubspec`, lints y la librería. Cada dependencia se agrega en la entrega que la usa.
- Sistema de diseño en `lib/design_system/`:
  - tokens de `design/tokens.json`: colores (con los 6 tintes del listado y los 18 de tipo), escala de texto, espaciados, radios, duraciones y breakpoints;
  - `AppPalette` como extensión del tema (`context.palette`) y un único `ThemeData` oscuro;
  - la regla de columnas por ancho y por escalado de texto (spec, F4), en `AppBreakpoints.listColumns`;
  - "reducir movimiento" resuelto en un solo lugar, `AppMotion.resolve`.
- Fuentes Space Grotesk e Inter incluidas como assets (subconjunto latino, licencia OFL junto a los archivos). No se bajan en tiempo de ejecución, así funcionan sin red.
- Textos en `lib/l10n/arb/app_en.arb`. El código generado no se commitea: lo crea `flutter pub get`.
- Íconos de la app (de `design/icons/`) instalados en Android, iOS y Web, y el nombre visible "Pokédex" en las tres plataformas. En el manifiesto de Web se quitó el bloqueo de orientación vertical que trae la plantilla: el spec pide no bloquear la orientación.
- `Makefile` con `make check`: formato, análisis y tests de la app y de cada paquete.
- Una pantalla provisoria que muestra el título con el tema aplicado. La reemplaza la entrega 1.

## Cómo se verificó

| Verificación | Resultado |
|---|---|
| `make check` | Pasa: formato sin cambios, análisis sin observaciones, 31 tests |
| `flutter build web --release` | Compila |
| `flutter build apk --debug` | Compila |
| `flutter build ios --simulator --debug` | Compila |
| Persistencia de `sembast_web` en Chrome | Un contador guardado en IndexedDB dio 1, 2 y 3 en tres sesiones seguidas de Chrome con el mismo perfil |
| Service worker del build de Web | El archivo generado solo se da de baja a sí mismo: no guarda la aplicación |

Los tests cubren la regla de columnas en cada ancho (con y sin texto grande), el layout del detalle por ancho, el ciclo de tintes (incluidos los ids altos), los 18 tipos con su color de texto y el respaldo para un tipo desconocido, y que la app arranca con el tema y los textos.

La prueba de persistencia fue una verificación temprana de riesgo con código descartable, que no queda en el repo. `sembast` se agrega como dependencia en la entrega 3.

## Revisión del PR

Un agente independiente, de solo lectura, revisó la rama con el skill `pr-review`. No encontró bloqueos. Se corrigió:

- `make check` fallaba en un clon limpio, porque el código de localización se genera con `flutter pub get`. Ahora `check` empieza por `get`.
- El texto de cuerpo heredaba el espaciado entre letras por defecto de Material. Ahora es cero, como en el diseño.
- El id personal del equipo de Apple (`DEVELOPMENT_TEAM`) quedaba en el proyecto de iOS. Se quitó: quien compile para un dispositivo pone el suyo.
- Los tests de la paleta eran débiles. Ahora un test compara todos los colores, los tintes y los 18 tipos contra `design/tokens.json`.

Se dejó como está, a conciencia: los tokens que todavía no usa ninguna pantalla (anillo de foco, velo del hero, medidas de animación) se agregan en la entrega que los estrena.

## Qué no se verificó

- La app no se ejecutó en un dispositivo ni en un simulador: solo se compiló para Android e iOS.
- Las fuentes no se revisaron a ojo en pantalla.
- La conservación del listado y del scroll al navegar se verifica en la entrega 2, cuando exista el router.

## Decisiones tomadas en esta entrega

- **`public_member_api_docs` desactivada en la app y activa en los paquetes.** `very_good_analysis` exige comentario de documentación en cada miembro público. En los paquetes ese API es el contrato entre capas; en la app generaba comentarios que repiten el nombre.
- **Paquetes vacíos.** Se crean ahora para fijar la estructura y que `make check` ya los recorra, sin adelantar código de otras entregas.
- **`design_system/theme` y `design_system/tokens` separados.** Los tokens son valores; el tema es cómo llegan a los widgets.

## Fuera de esta entrega

CI (opcional P3), componentes reutilizables (se crean en la entrega que los estrena), router, Cubits y dependencias de red y almacenamiento.

## Esfuerzo real

| Tipo | Tiempo |
|---|---|
| Ejecución automática del agente | Unos 10 minutos de reloj (15:38 a 15:48 del 30/11/2026), incluidas las compilaciones |
| Trabajo humano (revisión de esta entrega) | A completar por Martín |
| Esperas | A completar |
