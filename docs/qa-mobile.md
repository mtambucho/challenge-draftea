# QA mobile — Pokédex

Fecha: 01/12/2026, America/Montevideo. Base revisada: `b380bc4c70ce5a813a5d1d05c263272179412423`. Criterios: enunciado `docs/challenge.pdf`, `CLAUDE.md` y F1–F4/F6 y sección 7 de `docs/spec.md`.

**Resultado:** el flujo principal online/offline pasa en el emulador Android con datos de prueba limpios. Se confirmó **una falla visual al 200 % (M01), posteriormente corregida y verificada en Android**. El retest se detalla debajo del hallazgo original. iOS tiene verificación parcial en simulador; su flujo offline permanece **no verificado**. No se probaron dispositivos reales. Una compilación exitosa no se cuenta como prueba funcional.

## Entorno

| Elemento | Identificación y alcance |
|---|---|
| Host | MacBook Pro ARM64, macOS 26.5.2 (25F84). |
| SDK | FVM, Flutter 3.50.1, revisión ae9b586f34; Dart 3.14.0. Todos los comandos Flutter se ejecutaron con `fvm flutter`. |
| App | `com.mtambucho.pokedex`, 0.1.0+1, debug. Android minSdk 24 / targetSdk 36. |
| Android probado | **Emulador** Pixel 8 Pro, Android 17/API 37, ARM64, 1344 × 2992 px, 480 dpi; ADB `emulator-5554`. |
| Android disponible | AVD `Pixel` y `Pixel_8_Pro`. Ninguno estaba conectado al empezar. Pixel quedó unauthorized; Pixel 8 Pro arrancó autorizado sin cargar snapshots. |
| iOS probado | **Simulador** iPhone 17, iOS 26.5, UDID `E915B24D-9A46-4F07-9E4B-62923AACB230`, ya encendido al empezar. |
| Otros simuladores iOS | iPhone 17 Pro y Pro Max, iOS 26.5, disponibles pero apagados; no probados. |
| Hardware real | Xcode detecta dos iPhone offline, con iOS 18.6.2 y 26.5. Flutter devuelve error -27 al intentar conexión inalámbrica. No había Android físico conectado. **Ninguno probado.** |
| Herramientas | FVM, ADB, simctl, capturas, UIAutomator y CUA. El usuario autorizó explícitamente ADB para gestos y lectura de accesibilidad. |

Arranque ejecutado:

```sh
fvm flutter devices
fvm flutter emulators
fvm flutter run -d E915B24D-9A46-4F07-9E4B-62923AACB230 --no-pub
# Android: arranque del AVD sin borrar sus datos
emulator -avd Pixel_8_Pro -no-snapshot-load -no-snapshot-save
fvm flutter run -d emulator-5554 --no-pub
```

### Aislamiento de los datos Android

El perfil Owner contenía todas las páginas del listado y varios detalles de pruebas anteriores. Algunos sprites, desde #041, tenían archivos físicos de **0 bytes** aunque sus metadatos declaraban otra longitud; aparecieron placeholders y errores de decodificación. No se conoce cómo se produjo ese estado y **no se atribuye a una regresión de esta revisión**.

Se creó el usuario efímero **QA-Draftea, id 10**, y se habilitó allí la misma app instalada con FVM, con almacenamiento nuevo. El flujo completo de abajo se repitió en ese perfil. Los sprites se descargaron correctamente y no hubo archivos vacíos. No se borró la caché del Owner. Al terminar se volvió al usuario 0 y se detuvo el perfil efímero; Android lo retiró.

### Evidencia

Las capturas y volcados están en **`/tmp/draftea-qa-mobile/`**, fuera del repo para respetar la instrucción de cambiar únicamente este documento. Son archivos temporales; deben conservarse antes de limpiar `/tmp`. Las observaciones, extractos y coordenadas relevantes quedan también transcritos aquí.

- Recorrido Android limpio online: `android-clean-ready.png`, `android-clean-online-01..21.png`, `android-clean-online-final.png`; vistas de conjunto `android-clean-sheet-1.jpg` y `android-clean-sheet-2.jpg`.
- Recorrido después de matar el proceso y reabrir offline: `android-clean-offline-start.png`, `android-clean-offline-01..21.png`, `android-clean-offline-final.png`; `android-offline-sheet-1.jpg` y `android-offline-sheet-2.jpg`.
- Cada tramo tiene su XML de accesibilidad. Hay copias de la base Sembast, metadatos SQLite de imágenes y listado de archivos; no se modificaron para simular resultados.
- Logs de arranque: `ios-run.log`, `android-run.log`, `android-emulator.log`, `android-emulator-clean.log`.

## Pasa

Los resultados se limitan al dispositivo y las muestras indicados.

| ID / criterio | Pasos | Esperado | Observado / evidencia |
|---|---|---|---|
| A01 — Android, listado y dos páginas, F1 | En perfil limpio, abrir con red, recorrer la grilla por tramos superpuestos hasta #080 y esperar los sprites. | Nombres, números e imágenes; paginación sin perder cards. | #001–080 visibles con sprites en las capturas del recorrido. Las páginas persistidas tienen claves 0 y 40. Todos los sprites 1–80 aparecen en metadatos de caché y no hay archivos físicos vacíos. Al acercarse a #080 se precargó además la página offset 80: quedaron 120 datos guardados, sin que se recorrieran todos sus sprites. |
| A02 — Android, detalle, F2 | Abrir Bulbasaur y esperar el artwork; abrir Slowpoke desde el listado desplazado. | Artwork, nombre, número y datos de detalle. | Bulbasaur #001, Grass/Poison, 0.7 m, 6.9 kg y total 318; artwork visible. Slowpoke también carga su artwork. `android-clean-detail.png`, `android-clean-slowpoke.png`. En Charmeleon se recorrieron los seis stats, total 405, Blaze y Solar-Power/Hidden. |
| A03 — Android, cierre completo y reapertura offline, F3 | `am force-stop --user 10`; activar modo avión y apagar WiFi/datos; comprobar red; abrir con `am start -W --user 10`. | App abre sin red y usa datos persistidos, sin depender del proceso anterior. | Antes de reabrir no había proceso de la app del usuario 10; solo permanecía el del Owner. `Active default network: none`, modo avión 1, WiFi 0, datos 0. Lanzamiento informa **COLD**. Aparece listado inicial. `android-clean-offline-start.png`. |
| A04 — Android, 80 sprites y detalle guardado offline, F3 | Después de A03, abrir Bulbasaur y recorrer de nuevo #001–080. | Mismos datos e imágenes ya vistas disponibles sin red. | Artwork de Bulbasaur y sprites de las primeras 80 cards visibles sin red, incluidos Slowpoke #079 y Slowbro #080. Se inspeccionaron ambas hojas de capturas offline. `android-clean-offline-bulbasaur.png`, recorrido offline y `android-clean-offline-final.png`. |
| A05 — Android, detalle no visitado offline, F3 | En perfil limpio solo se habían visitado #001 y #079; sin red, abrir Ivysaur #002. | Estado offline con Retry. | “Not in your saved Pokédex”, explicación de que no está guardado y “Retry”. `android-clean-offline-unvisited.png` y XML. |
| A06 — Android, página no guardada y reintento, F1/F3 | Sin red, avanzar hasta después de #120, tocar Retry; luego recuperar red y reintentar. | Mantener los ítems, reintento al pie y ningún falso final. | Tras #120: “Couldn't load more”, “You're offline.” y “Retry”. Reintentar offline conserva el mismo pie y las mismas cards #115–120. Al recuperar red se guarda la página de clave 120. Antes existían solo claves 0, 40 y 80; después se agrega 120. No se capturó tráfico HTTP para auditar el offset del request directamente. `android-offline-footer.png`, `android-offline-footer-retry.png`, XML y bases antes/después. |
| A07 — Android, volver y mantener scroll, F2 | Desde #079, abrir detalle y volver con botón de la app. Repetir desde #005 usando Atrás de Android. | Conservar listado y posición de scroll durante la sesión. | Las listas no vacías de nombres/números y **bounds de todas las cards visibles coinciden exactamente** antes/después en ambos casos. `android-clean-scroll-before.xml`, `android-clean-scroll-after.xml`, `android-system-back.xml`, `android-rotation-after.xml`. |
| A08 — Android, landscape y rotación desplazada, F4 | Rotar listado desplazado portrait → landscape → portrait; repetir con detalle desplazado al 200 %. | Layout por ancho; conservar estado y scroll al volver a la orientación inicial. | Listado pasa de 2 a 5 columnas a escala normal y vuelve a los mismos bounds. Detalle horizontal con artwork fijo a la izquierda y panel derecho desplazable. En el detalle al 200 %, todos los textos y bounds del XML coinciden antes/después del ciclo de rotación, sin reiniciar el detalle. `android-rotation-*.png/xml`, `android-detail-rotated-scrolled.png`, `android-detail-rotation-after.xml`. |
| A09 — Android, listado al 200 %, F4/F6 | Fijar `font_scale=2.0`, ver listado portrait y landscape y desplazar hasta mostrar completos los nombres. | Grilla adaptada, nombres sin cortes ni superposición. | Una columna portrait y tres landscape. Bulbasaur, Ivysaur, Charmander, Charmeleon y Charizard legibles en las muestras recorridas. `android-clean-list-200.png`, `android-clean-list-200-landscape-names.png`. El detalle al 200 % fallaba en la revisión inicial; **M01 corregida**, ver retest. |
| I01 — iOS, listado y detalle básicos, F1/F2 | Iniciar en iPhone 17 simulado, observar primeras cards, abrir Bulbasaur. | Nombre, número, sprites y detalle con artwork. | Dos columnas y sprites iniciales. Bulbasaur #001 con artwork, Grass/Poison, 0.7 m, 6.9 kg, total 318. `ios-initial.png`, `ios-detail.png`. No se auditó si esos datos venían de red o caché previa. |
| I02 — iOS, landscape y volver, F2/F4 | Desplazar listado, rotar, abrir Spearow y volver con el botón. | Layout horizontal utilizable y mismo listado/scroll al volver. | Cuatro columnas en el ancho disponible; detalle lado a lado, panel derecho desplazable. Al volver reaparece fila #021–024 en la misma posición visual, con las mismas filas parciales superior/inferior. No se midió offset numérico. `ios-landscape-list.png`, `ios-landscape-detail.png`, `ios-return-scroll.png`, capturas CUA de la sesión. |
| I03 — iOS, cierre y reapertura **con red** | `simctl terminate`, comprobar ausencia en `launchctl list`, `simctl launch`. | Proceso nuevo y listado visible. | PID anterior 7636; nuevo 19253; runner pierde conexión al proceso cerrado. Listado y sprites iniciales visibles después de reabrir. `ios-relaunch-online.png`. **No demuestra offline.** |

## Falla detectada y corregida

### M01 — botón de volver se superpone al peso en detalle al 200 %

**Estado actual:** corregida en la rama `fix/detail-navigation-qa`; ver retest. Se conserva debajo la reproducción original.

**Severidad original:** media (P2). **Requisito:** F6, texto al 200 % sin superposiciones. Confirmado en Pixel 8 Pro **emulado**, Android 17/API 37. No confirmado en iOS.

**Pasos mínimos:**

1. Poner texto del sistema al 200 % (`adb shell settings --user <usuario> put system font_scale 2.0`).
2. En portrait, abrir Charmeleon #005 desde el listado y esperar su detalle.
3. Desplazar el detalle hacia arriba hasta llegar al final, donde aparecen stats y habilidades. En este emulador se reprodujo con dos swipes de `(670,2500)` a `(670,1100)`, duración 650 ms.

**Esperado:** el botón de volver y los textos permanecen legibles, sin ocupar el mismo espacio.

**Observado:** el botón fijo de volver cubre parte de **“19.0 kg”**. La superposición queda visible con el scroll detenido en el fondo. Se observó primero después de rotar y se confirmó de nuevo abriendo el detalle en portrait y scrolleando, **sin rotación**. Las habilidades y stats son accesibles; no es un bloqueo de navegación.

**Evidencia:** `android-repro-200-top.png`, `android-repro-200-bottom.png` y `android-repro-200-bottom.xml`. Bounds del XML, en px:

```text
Back to Pokédex: [36,187][180,331]
19.0 kg:        [120,214][567,361]
Intersección:   [120,214][180,331] = 60 × 117 px
```

La captura muestra la flecha sobre el primer dígito del peso. SHA-256 de `android-repro-200-bottom.png`: `f4a0e9ae0b528de7f6aaeae5e9896e679fa2d30e1c5acca8ed173d0663e22a3b`.

### Retest de M01 — pasa en Android

Corrección aplicada sobre el código de `f3974d5` el 01/12/2026, por autorización posterior del usuario para corregir el hallazgo. En el layout apilado, la navegación queda en una franja fuera del viewport del scroll. La franja crece si el aviso de datos guardados ocupa varias líneas. El botón sigue montado en la vista para conservar su foco; el layout horizontal conserva su estructura.

| Verificación | Esperado | Observado / evidencia |
|---|---|---|
| Charmeleon #005, portrait, texto del sistema 2.0, dos swipes hasta el fondo | No pintar texto debajo del botón. | Pasa. Botón `[36,187][180,331]`; viewport desplazable `[0,367][1344,2920]`, sin intersección. El peso se puede leer antes de llegar al fondo y deja de pintarse al salir del viewport, sin pasar detrás del botón. `fix-detail-200-top.png`, `fix-detail-200-bottom.png/xml`. |
| Rotar el detalle desplazado al 200 % y volver | Conservar posición y datos. | Pasa. Todos los textos y bounds del XML antes/después coinciden. `fix-detail-200-landscape.png`, `fix-detail-rotation-after.xml`. |
| Volver al listado con botón de la app y Atrás de Android | Conservar cards y scroll. | Pasa en ambos casos: las listas no vacías de cards y sus bounds coinciden con la muestra previa. `fix-list-before.xml`, `fix-list-after.xml`, `fix-list-system-back.xml`. |
| Pruebas de regresión | Detectar el defecto anterior y proteger botón/aviso al 200 %. | Los dos tests nuevos fallaron antes del arreglo y pasan después. Cubren el texto desplazado y un aviso que crece a varias líneas. `regression-before.log`, `regression-after.log`. |
| Verificación completa con FVM | Formato, análisis y tests correctos. | `make check` pasa: 115 archivos formateados sin cambios, sin hallazgos de análisis, 274 tests de app + 71/33/51 de paquetes = **429 tests**. `fix-make-check.log`. |

No se repitió el flujo completo offline por este cambio de layout. Las pruebas offline anteriores conservan su alcance; no se amplía la verificación iOS ni de lectores de pantalla. El primer arranque debug tras instalar mostró una aserción transitoria en `PokedexHeader`/`TextPainter` antes de que el listado quedara visible. Un nuevo arranque frío mostró el listado sin repetir esas aserciones; su causa queda sin caracterizar, aparte de M01. Logs: `fix-android-run.log`, `fix-relaunch-logcat.txt`.

Esfuerzo de la corrección: intervalo registrado 13:24–13:28 local, más la lectura previa de instrucciones no cronometrada. Ejecución automática y esperas de tests/compilación dentro de ese intervalo; dirección humana mediante autorización del usuario, sin tiempo humano medido. Sin commit, push ni PR realizados por este agente.

## No verificado

| Caso | Pasos intentados / esperado | Observado y límite |
|---|---|---|
| iOS: dos páginas completas y reinicio offline, F3 | Recorrer #001–080 y detalle, terminar proceso, quitar realmente la red y reabrir; ver datos e imágenes, detalle ausente y Retry de página no guardada. | Recorrido parcial: imágenes hasta zona #025–028 y AX hasta #032. Gestos CUA intermitentes y llamadas que en ocasiones tardaron varios minutos. No se completó el segundo offset. El simulador no ofrece modo avión/WiFi en los Ajustes observados ni aislamiento de red en Features. No se cortó la red del Mac. **Todos los casos offline iOS quedan pendientes**; Android no los sustituye. |
| iOS: texto exactamente al 200 %, F6 | Escalar al 200 % y recorrer listado y detalle. | Se probó `content_size accessibility-extra-large`, sin medir su equivalencia exacta al 200 %. Listado pasa a una columna y detalle horizontal permite scroll; nombres grandes se dividen en líneas. No se recorrió todo el detalle. `ios-large-text-list.png`, `ios-large-text-detail.png`. No se aprueba el 200 % exacto. |
| iOS: conservación exacta con rotación, F4 | Rotar listado y detalle desplazados y comparar posición. | Listado sigue desplazado y cambia de columnas; no se midió offset/áncora. No se completó un ciclo comparable del detalle desplazado. I02 cubre layout y retorno visual, no toda esta condición. |
| VoiceOver, F6 | Activarlo y recorrer card y detalle. | No aparece VoiceOver en Accessibility del simulador. AX expone `Bulbasaur, number 1` y `Back to Pokédex`; eso no verifica voz, orden ni foco de VoiceOver. `ios-accessibility-settings.png`. |
| TalkBack: recorrido y anuncios completos, F6 | Activar lector, recorrer una card y el detalle, confirmar nombre/número y exclusión de decoraciones. | **Se intentó con TalkBack activo.** `dumpsys accessibility` confirma servicio conectado y habilitado; TTS se conecta a `com.google.android.tts`. Se observó foco verde en `Back to Pokédex` dentro del detalle de Charmeleon. Los taps/swipes inyectados no dieron un recorrido reproducible y no se verificó audio. Por tanto los anuncios de las cards, orden completo y exclusión de decoraciones quedan pendientes. `android-talkback-final-dumpsys.txt`, `android-talkback-card.png`, `android-talkback-detail.xml`, `android-talkback-log.txt`. |
| Red conectada sin salida, sección 7 | Conservar WiFi y bloquear Internet/API; detalle no visitado debería mostrar “Can't reach the server”. | No ejecutado. Modo avión prueba ausencia de redes, no este caso. |
| Dispositivos reales | Repetir los seis puntos solicitados en iOS y Android físicos. | Ninguno conectado y autorizado disponible. No se extrapolan los resultados de emulador/simulador. |

## Bloqueos del entorno y reproducción

**Primer AVD Android:** `fvm flutter emulators --launch Pixel` no dejó dispositivo conectado. Arrancarlo directamente con `emulator -avd Pixel -no-snapshot-save` produjo `emulator-5554 unauthorized`; reiniciar ADB no lo resolvió. Log: `adb: device unauthorized. This adb server's $ADB_VENDOR_KEYS is not set`. No se cambiaron claves. Se apagó ese AVD y el Pixel 8 Pro arrancó autorizado con `-no-snapshot-load`.

**Caché previa corrupta:** en Owner, recorrer hasta Zubat #041 muestra placeholder. La entrada SQLite para `/41.png` declara longitud 577, pero `cache/pokemonImages/91b8aa50-ed93-11f1-90c0-69f8697af852.png` mide 0 bytes. Log: `ImageDecoder$DecodeException ... Input contained an error`. Evidencia: `android-images-now.sqlite`, `android-decode-log.txt`, `android-online-sheet-1.jpg`. En el perfil limpio se descargaron y mostraron correctamente esos sprites. Se conserva como limitación del estado inicial; falta reproducir la creación de los archivos vacíos antes de afirmar que existe un bug de caché en la app.

**CUA:** no reconoce el ejecutable Qt del emulador Android (`Invalid app`). Se continuó con ADB tras autorización explícita del usuario. En iOS algunas acciones de scroll/drag no cambiaban la pantalla; no hubo reproducción independiente que permitiera atribuirlo a la app.

## Restauración y alcance de cambios

- Host: no se modificó su conectividad.
- Android: antes de apagar, red activa (`Active default network: 107`), modo avión **0**, WiFi **1**, datos **1**. Texto **1.0**, autorrotación **1**, rotación **0**; servicios de accesibilidad del Owner **null**, iguales al inicio.
- TalkBack desactivado en el perfil de QA. Se volvió al usuario **0**; al detener el usuario efímero, `pm list users` mostró únicamente Owner. No se borraron los datos originales del Owner.
- Se apagaron los AVD iniciados durante este QA. `adb devices -l` quedó vacío, como al empezar.
- iOS: texto original `large` restaurado y comprobado con simctl; orientación portrait restaurada. VoiceOver no se activó. El simulador original sigue encendido y la app quedó en el listado.
- En la fase inicial de QA solo se escribió **`docs/qa-mobile.md`**. Tras autorizar el usuario el arreglo, se cambiaron `pokemon_detail_layout.dart`, sus tests y este informe. README recibió cambios y commits externos durante la sesión; este agente no lo editó ni revirtió. Hasta finalizar el retest no se realizaron commits, push ni PR por este agente. Posteriormente, el usuario autorizó los commits y la apertura del PR. Al terminar el retest se restauraron texto 1.0, autorrotación 1 y rotación 0; modo avión 0, WiFi/datos 1, y se apagó el emulador.

## Resumen para el agente del README

> QA en **emulador Pixel 8 Pro / Android 17**: pasan listado de 80 Pokémon y sprites, cierre real y reapertura offline, detalle guardado con artwork, detalle no visitado con estado offline, Retry al pedir una página no guardada y recuperación con red, regreso con scroll y rotación de listado/detalle. **M01 corregida y verificada en Android:** la navegación tiene espacio reservado y ya no se superpone al peso al 200 %. Pasan los dos tests de regresión, rotación y retorno con scroll; `make check` pasa con 429 tests. TalkBack fue activado, pero su recorrido y anuncios completos no se verificaron. En **simulador iPhone 17 / iOS 26.5**, listado/detalle básicos, landscape y retorno visual pasan parcialmente; offline y 200 % exacto siguen pendientes. **Sin pruebas en hardware real.**

Se consultó el árbol de colaboración al inicio y al terminar: solo está `/root`. **No hay un agente del README direccionable en esta sesión**, por lo que no se pudo enviar un mensaje directo. El resumen queda listo aquí para que ese agente lo incorpore, sin modificar README desde este trabajo.

### Validación previa al PR

La rama del PR se preparó sobre `origin/main` actualizado (`58d9053`), incluyendo únicamente los tres archivos de esta tarea. `make check` volvió a pasar: formato de 120 archivos sin cambios, análisis sin hallazgos y **478 tests** (313 de app + 71/33/61 de paquetes). Este check automatizado no amplía la cobertura funcional móvil descrita arriba; no se repitió el QA nativo sobre esta nueva base. Log local: `/tmp/draftea-qa-mobile/pr-updated-main-check.log`.
