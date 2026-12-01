---
name: pr-review
description: Checklist para revisar un PR de la Pokédex contra el spec, la arquitectura y las convenciones del proyecto.
when_to_use: Usar al revisar un PR o una rama antes del merge. La revisión es de solo lectura: reporta hallazgos, no modifica archivos.
---

# Revisión de un PR

Quien revisa no escribió el código y no asume que funciona. Cada hallazgo cita archivo y línea, y dice qué entrada concreta produce qué resultado incorrecto.

## 1. Alcance

- [ ] El PR corresponde a una entrega de la sección 6 del spec y no trae cambios de otra.
- [ ] Cada criterio de aceptación de la feature está cubierto por un test o por un paso manual informado.
- [ ] No agrega funcionalidad que el spec no pide.
- [ ] Si cambió el alcance, el spec y `decisiones.md` están actualizados en el mismo PR.

## 2. Capas

- [ ] Ninguna vista importa el repositorio, `dio`, `sembast` ni los paquetes de clientes.
- [ ] Ningún Cubit importa `dio`, `sembast` ni los paquetes de clientes.
- [ ] Solo `main` (o el arranque de la app) crea los clientes.
- [ ] Los paquetes no importan Flutter.
- [ ] El repositorio lanza únicamente sus propios errores.
- [ ] `design_system/` no importa ninguna feature.

Este límite no lo impone el compilador (D1): se revisa acá.

## 3. Comportamiento que suele fallar

- [ ] Paginación: el offset avanza solo tras un éxito; el reintento usa el mismo offset; no hay duplicados.
- [ ] Refresh: invalida las cargas en curso; si falla, conserva lo visible.
- [ ] Caché: una respuesta inválida no pisa un dato válido; una falla de escritura no impide mostrar el dato remoto; un 404 gana sobre el dato guardado.
- [ ] El final del listado sale de `next == null`, nunca de una página que falta en la caché.
- [ ] "Offline" aparece solo cuando, después de una falla sin respuesta, el sistema informa que no hay ninguna red; con red, "Can't reach the server" (D19).
- [ ] Hay una sola instancia del Cubit del listado, creada por encima del router; su Page no crea otra.
- [ ] "Not found" no ofrece reintento; los errores recuperables sí.
- [ ] El id sale de la `url` del ítem, no de su posición.
- [ ] No hay un request de detalle por ítem del listado.

## 4. Interfaz

- [ ] Sin colores, tamaños de texto, espaciados ni duraciones escritos en las pantallas.
- [ ] Sin textos fijos fuera del ARB.
- [ ] Layout por ancho, no por orientación.
- [ ] Lo que se toca recibe foco y se activa con teclado; imágenes con etiqueta o marcadas como decorativas.
- [ ] Listas perezosas; sin blur.

## 5. Tests

- [ ] Los tests fallarían si el comportamiento se rompiera (no solo "renderiza").
- [ ] Mocks privados al archivo; sin estado compartido entre tests.
- [ ] Parsers probados con fixtures, incluidos campos opcionales nulos y una respuesta inválida.

## 6. Documentación y commits

- [ ] Existe la nota de la entrega en `docs/features/`, con el esfuerzo real.
- [ ] Commits atómicos, en inglés, en Conventional Commits y sin línea de co-autoría.
- [ ] No hay secretos, archivos generados innecesarios ni cambios ajenos a la entrega.

## Informe

Una lista ordenada de más a menos grave. Para cada hallazgo:

- **Dónde:** archivo y línea.
- **Qué pasa:** entrada o situación concreta y resultado incorrecto.
- **Gravedad:** bloquea el merge, conviene corregir, o detalle.

Si no hay hallazgos, decirlo, e indicar qué se revisó y qué no se pudo comprobar.
