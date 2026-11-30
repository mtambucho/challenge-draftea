---
name: sdd
description: Flujo spec-driven de cada entrega del challenge, con sus puertas de aprobación humana.
when_to_use: Usar al empezar una entrega, antes de proponer un commit, antes de abrir un PR y ante cualquier cambio de alcance.
---

# Flujo de una entrega

El spec ([docs/spec.md](../../../docs/spec.md)) está cerrado. Cada entrega de su sección 6 sigue estos pasos, en orden.

## Puertas que no se saltan

- **Nada se commitea sin que Martín apruebe el resumen.**
- **Nada entra a `main` sin que Martín haga el merge.** El agente no hace `git push` a `main` ni `gh pr merge`.
- **El alcance no cambia en silencio.** Si algo del spec no se puede cumplir o conviene cambiarlo, se frena, se explica y se actualiza el spec antes de tocar código.
- **Prioridad del tiempo.** Requisitos funcionales, pruebas y documentación van antes que cualquier pulido. Se registra el tiempo real de cada entrega.

## Pasos

1. **Leer** la feature en el spec, sus criterios de aceptación y las decisiones que cita.
2. **Rama nueva** desde `main` actualizado, con el nombre de la sección 6 del spec.
3. **Implementar** solo lo de esa entrega. Los tests van en la misma rama.
4. **Verificar** con `make check`. Lo que el spec pide comprobar a mano, se comprueba a mano.
5. **Documentar:**
   - nota en `docs/features/NN-nombre.md`, de menos de una página: qué se hizo, cómo se verificó, qué quedó afuera y el esfuerzo real (trabajo humano, ejecución automática, esperas);
   - si hubo un trade-off nuevo, su fila en `docs/decisiones.md`.
6. **Resumen a Martín:** qué cambió, salida real de las verificaciones, qué no se pudo verificar y qué decisiones tomó el agente por su cuenta. Sin "debería funcionar": se informa lo que se corrió.
7. **Con su OK:** commits atómicos en Conventional Commits, en inglés y sin línea de co-autoría; push de la rama; PR contra `main` con el resumen.
8. **Revisión del PR** con el skill `pr-review`. Los hallazgos se corrigen en la misma rama.
9. **Merge:** lo hace Martín.

## Commits

- Uno por cambio coherente: se puede revisar y revertir solo.
- `feat:`, `fix:`, `test:`, `docs:`, `chore:`, `refactor:`. Asunto en imperativo, de menos de 72 caracteres.
- El cuerpo explica el porqué cuando no es obvio.

## Si algo falla

- Un test rojo no se silencia ni se borra: se arregla la causa o se informa.
- Si una decisión del spec resulta inviable en una plataforma, se informa con la evidencia y se propone la alternativa. No se resuelve por fuera del spec.
