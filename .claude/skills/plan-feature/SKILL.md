---
name: plan-feature
description: Busca con gh la issue indicada por el usuario, genera un plan de implementación (con TDD) y lo deja como comentario en la propia issue. Úsala cuando el usuario pida planificar, diseñar o preparar una issue, feature o bug antes de implementarlo.
argument-hint: <nº de issue>
---

# plan-feature

Genera un plan de desarrollo para la issue indicada y lo publica **como comentario en esa misma issue** con `gh`. **Solo planifica: no implementes código ni modifiques archivos del repositorio.**

Entrada del usuario: $ARGUMENTS

## Pasos

### 1. Obtener la issue con gh

- El usuario debe dar un **número de issue**. Si no lo da, pídelo y detente.
- Comprueba que `gh` está disponible y autenticado (`gh auth status`). Si no, díselo al usuario y detente.
- Lee la issue completa, con comentarios: `gh issue view <num> --comments` (y `--json title,body,labels,state,comments` si necesitas estructura).
- Si la issue no existe o está cerrada, avísalo y detente (si está cerrada, pregunta si aun así se planifica).
- **Si ya hay un plan** (un comentario cuya primera línea es `<!-- plan-feature -->`): no publiques otro. Muéstrale al usuario que ya existe y pregunta si quiere reemplazarlo; solo en ese caso edítalo con `gh api -X PATCH repos/{owner}/{repo}/issues/comments/<id> -F body=@<fichero>`.
- Identifica si es una **feature** o un **bug**.
- No preguntes al usuario por cosas que puedas resolver leyendo el código. Lo que no puedas resolver va a la sección "Dudas abiertas".

### 2. Investigar el código

Antes de escribir el plan, lee lo necesario para que las tareas sean concretas y reales:

- `CLAUDE.md` y, si afectan al cambio, `docs/dominio/` y `docs/arquitectura/`.
- Los módulos implicados. Identifica el estilo que aplica (hexagonal en `contexts/employee`, por capas en `restaurant`, `dish`, `ingredient`, `order`; o el patrón de `features/` en los frontends).
- Tests existentes que se parezcan, para seguir sus convenciones (vitest en la API; no hay tests en frontends ni en `web-shared`).
- Para un bug: reproduce o localiza la causa raíz y descríbela en el Contexto.

Usa rutas de archivo reales, nunca inventadas.

### 3. Redactar el plan

- Escribe el plan en un fichero temporal dentro del directorio scratchpad de la sesión (nunca en el repositorio; no se crea carpeta `plans/`).
- **Parte de la plantilla** `assets/template.md` (junto a este SKILL.md), respetando sus secciones y su orden. Rellena todas las secciones; no elimines ninguna. `Issue` = `#<num>`.
- La **primera línea** del fichero debe ser el marcador `<!-- plan-feature -->` (así `implement-plan` reconoce el comentario como plan).
- Estado de las tareas: `⬜ Pendiente`.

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

### 5. Publicar el plan en la issue

- Publícalo como comentario: `gh issue comment <num> --body-file <fichero-temporal>`.
- Verifica que quedó publicado (`gh issue view <num> --comments`) y obtén la URL del comentario.
- Si el comentario supera el límite de GitHub (65536 caracteres), divide las tareas en varios comentarios, y deja el marcador solo en el primero.

### 6. Entregar

- Muestra al usuario la URL del comentario con el plan.
- Resume en pocas líneas: objetivo, número de tareas y **las dudas abiertas** (para que las responda).
- No empieces a implementar. Dile que, para implementar, use `implement-plan` con el número de la issue.
