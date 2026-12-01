---
name: implement-plan
description: Busca con gh la issue indicada, lee el plan que tiene comentado y lo implementa tarea por tarea con TDD estricto, un commit por tarea, y deja la PR preparada para revisión. Si la issue no tiene plan, no implementa y avisa de que primero hay que planificarla. Úsala cuando el usuario pida implementar, ejecutar o desarrollar una issue.
argument-hint: <nº de issue>
---

# implement-plan

Implementa la issue indicada en `$ARGUMENTS`. El plan comentado en la issue es la fuente de verdad: sus tareas, su orden y sus criterios de aceptación.

## Antes de empezar

1. **Número de issue.** Si el usuario no lo ha dado, pídelo y detente.
2. **gh.** Comprueba `gh auth status`. Si no está disponible o autenticado, avisa y detente.
3. **Lee la issue** con `gh issue view <num> --comments` (y `--json title,body,state,comments` para ubicar comentarios). Lee también `CLAUDE.md`.
4. **Busca el plan.** Es el comentario cuya primera línea es `<!-- plan-feature -->` (si hay varios, el más reciente; si el plan está repartido en varios comentarios, únelos en orden).
   - **Si no hay plan: NO implementes nada.** Dile al usuario, claramente, que la issue #<num> no tiene plan y que primero debe planificarla con `plan-feature <num>`. Detente ahí: sin ramas, sin cambios, sin PR.
5. **Dudas abiertas (sección 6 del plan).** Si hay dudas sin respuesta (mira también los comentarios posteriores de la issue, que pueden contestarlas), usa la *propuesta por defecto* y dilo en una línea al empezar. Solo pregunta si una duda bloquea de verdad.
6. **Estado del repositorio.** Ejecuta `git status`.
   - Si no es un repositorio git, avisa y detente.
   - Si hay cambios ajenos al plan, no los toques ni los metas en tus commits (añade siempre archivos concretos, nunca `git add .` ni `-A`).
   - No hagas `--amend` ni `reset --hard`. `push` solo en el paso de entrega de la PR.
7. **Rama de trabajo.** Nunca implementes sobre `main` ni sobre `development`. La rama sale de `development`:
   - **Nombre:** `<num>-<descripcion-kebab-case>` (2-5 palabras, minúsculas, sin acentos ni ñ, derivadas del título de la issue). Ejemplo: `12-recargar-datos-al-cambiar-restaurante`.
   - **Si ya existe** (local o remota, p. ej. `git branch -a --list "<num>-*"`), cámbiate a ella y continúa (reanudar).
   - **Si no existe:**
     1. Comprueba si existe `development` (`git branch --list development` y `git ls-remote --heads origin development`).
     2. Si **no existe**, créala desde `main`: `git switch main && git switch -c development`. Si tampoco existe `main`, detente y pregunta qué rama base usar.
     3. Si existe, cámbiate a ella (y, si hay remoto, `git pull --ff-only`; si falla, avisa en vez de forzar).
     4. Crea la rama desde `development`: `git switch -c <nombre-de-la-rama>`.
   - Si git se niega a cambiar de rama por conflicto con cambios locales, detente y avisa en lugar de descartar nada.
   - Confirma la rama con `git branch --show-current`.
8. **Línea base.** Ejecuta `npm test` y anota qué falla *antes* de tocar nada.
9. **Reanudar.** Si el plan ya tiene tareas marcadas como hechas (`✅ Hecha`), continúa por la primera pendiente.

## Bucle por tarea (en el orden del plan)

Para cada tarea pendiente, sigue **TDD estricto**:

1. **Rojo.** Escribe *solo* el test de la tarea (adaptado a la realidad del código si hace falta). Ejecútalo y **comprueba que falla, y por la razón esperada**. Si pasa a la primera, corrígelo antes de seguir.
2. **Verde.** Escribe el código **mínimo** para que pase. Ejecútalo y comprueba que pasa.
3. **Refactor.** Aplica el refactor indicado (o ninguno), con los tests en verde.
4. **Regresión.** Ejecuta la suite completa del paquete afectado (y `npx tsc --noEmit` si es TypeScript de la API). Todo en verde.
5. **Tareas sin test automático** (p. ej. frontend): ejecuta de verdad la verificación manual que describe la tarea (compilar, arrancar, comprobar) y deja constancia. No inventes una suite nueva.
6. **Commit de la tarea.** Añade **solo los archivos de tests y código de esa tarea**:
   - Conventional Commits en español: `<tipo>(<ámbito>): <descripción>`, con cuerpo breve si aporta y la referencia "Tarea N de la issue #<num>".
   - Termina el mensaje con las líneas de atribución que indique el sistema.
   - Comprueba con `git status` que no quedan cambios de esa tarea sin commitear.
7. **Marcar progreso en la issue.** Cambia `⬜ Pendiente` por `✅ Hecha` en esa tarea dentro del comentario del plan: guarda el cuerpo actualizado en un fichero temporal (scratchpad) y aplícalo con `gh api -X PATCH repos/{owner}/{repo}/issues/comments/<id> -F body=@<fichero>`. No se versiona ningún fichero de plan en el repositorio.

Si una tarea resulta mayor de lo previsto o el plan es incorrecto (ruta inexistente, API distinta), **no improvises en silencio**: haz el ajuste mínimo, anótalo como "Desviación" (qué cambió y por qué) en el comentario del plan y en la PR, y continúa.

Si algo te bloquea de verdad, detente, explica el bloqueo y pregunta. No marques como hecha una tarea que no lo está.

## Cierre: criterios de aceptación

Cuando todas las tareas estén hechas, **no has terminado**. Recorre la sección 5 (Criterios de aceptación) del plan:

1. Verifica cada criterio **de verdad**, con evidencia (test, comando, `curl`, comprobación manual). Leer el código no cuenta.
2. Si lo cumple, márcalo `- [x]` en el comentario del plan (mismo método `gh api -X PATCH`).
3. Si no lo cumple, corrige con el mismo ciclo TDD (test → arreglo → commit) y verifica de nuevo.
4. Si no se puede verificar en este entorno, dilo explícitamente y déjalo sin marcar.
5. Ejecuta la suite completa y `git status` por última vez.

## Dejar la PR preparada

Cuando todo esté verificado:

1. `git push -u origin <rama>` (autorizado por este paso de la skill; nunca `--force`).
2. Crea la PR contra **`development`** con `gh pr create --base development --head <rama> --title "<título conventional commit>" --body-file <fichero-temporal>`. Si el usuario indicó otra base, úsala.
   - Cuerpo (en español): resumen del cambio, lista de tareas del plan, cómo se verificó (comandos y resultado), desviaciones respecto al plan, criterios pendientes si los hay, y `Closes #<num>` para enlazar la issue.
   - Termina el cuerpo con la línea de atribución que indique el sistema para PRs.
   - Si falla algo porque la rama `development` no existe en el remoto, avísalo en lugar de apuntar a otra base en silencio.
3. Si procede, déjala lista para revisión (no draft). **No hagas merge ni la apruebes**.
4. Comenta en la issue un enlace a la PR: `gh issue comment <num> --body "PR lista para revisión: <url>"`.

## Entrega al usuario

Resume en pocas líneas: la URL de la PR, la rama usada (y si hubo que crear `development`), tareas completadas y commits (`git log --oneline`), criterios verificados y cómo, desviaciones y criterios pendientes.
