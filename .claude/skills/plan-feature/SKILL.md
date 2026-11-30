---
name: plan-feature
description: Genera un plan de implementación (con TDD) para desarrollar una nueva funcionalidad o arreglar un bug, y lo guarda en la carpeta plans/. Úsala cuando el usuario pida planificar, diseñar o preparar una feature, un issue o un bug antes de implementarlo.
argument-hint: <nº de issue o descripción de la funcionalidad/bug>
---

# plan-feature

Genera un plan de desarrollo para una nueva funcionalidad o la corrección de un bug. **Solo planifica: no implementes código de la aplicación ni modifiques archivos fuera de `plans/`.**

Entrada del usuario: $ARGUMENTS

## Pasos

### 1. Entender la petición

- Identifica si es una **feature** o un **bug**.
- Si se da un número de issue, intenta leerlo con `gh issue view <num>` (si `gh` no está disponible, o falla, usa `scripts/issues.json` o lo que haya escrito el usuario).
- Si no hay número de issue, usa `sin-issue` como valor de `<num_issue>`.
- No preguntes al usuario por cosas que puedas resolver leyendo el código. Lo que no puedas resolver va a la sección "Dudas abiertas".

### 2. Investigar el código

Antes de escribir el plan, lee lo necesario para que las tareas sean concretas y reales:

- `CLAUDE.md` y, si afectan al cambio, `docs/dominio/` y `docs/arquitectura/`.
- Los módulos implicados. Identifica el estilo que aplica (hexagonal en `contexts/employee`, por capas en `restaurant`, `dish`, `ingredient`, `order`; o el patrón de `features/` en los frontends).
- Tests existentes que se parezcan, para seguir sus convenciones (vitest en la API; no hay tests en frontends ni en `web-shared`).
- Para un bug: reproduce o localiza la causa raíz y descríbela en el Contexto.

Usa rutas de archivo reales, nunca inventadas.

### 3. Crear el archivo del plan

- Carpeta: `plans/` en la raíz del proyecto (créala si no existe).
- Nombre: `<fecha>-<num_issue>-<breve-descripcion>.md`
  - `<fecha>`: fecha de hoy en formato `YYYY-MM-DD`.
  - `<num_issue>`: número de issue sin `#`, o `sin-issue`.
  - `<breve-descripcion>`: 2-5 palabras en kebab-case, minúsculas, sin acentos ni ñ.
  - Ejemplo: `plans/2026-11-24-12-recargar-datos-al-cambiar-restaurante.md`
- Si el archivo ya existe, no lo sobrescribas: pregunta antes o añade un sufijo `-v2`.
- **Parte de la plantilla** `assets/template.md` (junto a este SKILL.md), respetando sus secciones y su orden. Rellena todas las secciones; no elimines ninguna.

### 4. Reglas de contenido

**Tareas**
- Cada tarea debe poder hacerse en **5-10 minutos como máximo**. Si es más grande, divídela.
- Cada tarea sigue **TDD** (rojo → verde → refactor) e incluye:
  1. El **test** que se escribe primero (código completo, o la aserción exacta) y el comando para ejecutarlo y ver que falla.
  2. El **código** mínimo necesario para que pase (código completo del cambio, no descripciones vagas).
  3. El comando para verificar que pasa y, si procede, qué refactorizar.
- Ordénalas de forma que el proyecto compile y los tests pasen al terminar cada una.
- Indica siempre las rutas de archivo exactas.
- Respeta las convenciones del proyecto: aliases de `tsconfig`, errores de dominio (no respuestas HTTP desde servicios), tests de BD con `NODE_ENV=test`, stores con signals, etc.
- Donde no haya infraestructura de tests (frontends, `web-shared`), no inventes una suite nueva en silencio: propón la verificación manual o el test mínimo viable y regístralo como decisión o duda.

**Alcance**
- Separa claramente qué entra y qué **no** entra, para evitar que el plan crezca.

**Criterios de aceptación**
- Deben ser verificables (observables o comprobables con un comando), no frases generales.

**Decisiones tomadas y dudas abiertas**
- *Decisiones*: todo lo que has resuelto por tu cuenta ante una ambigüedad (con el motivo y la alternativa descartada).
- *Dudas*: preguntas concretas para el usuario, cada una con tu propuesta por defecto y qué tareas del plan se verían afectadas según la respuesta.

### 5. Entregar

- Muestra al usuario la ruta del plan creado.
- Resume en pocas líneas: objetivo, número de tareas y **las dudas abiertas** (para que las responda).
- No empieces a implementar. Ofrece hacerlo cuando el usuario resuelva las dudas.
