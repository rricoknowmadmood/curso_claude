---
name: implement-plan
description: Busca con gh la issue indicada, lee el plan que tiene comentado y lo implementa en git worktrees (uno por agente y uno principal que integra) tarea por tarea con TDD estricto, y deja la PR preparada desde el worktree principal. Si la issue no tiene plan, no implementa y avisa de que primero hay que planificarla. Úsala cuando el usuario pida implementar, ejecutar o desarrollar una issue.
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
7. **Rama y worktree principal.** Toda la implementación se hace en **git worktrees**, nunca en el árbol de trabajo original, y nunca sobre `main` ni `development`. Ver la sección "Worktrees" más abajo: aquí se crea el worktree **principal**.
8. **Línea base.** En el worktree principal, ejecuta `npm install` si hace falta y `npm test` y anota qué falla *antes* de tocar nada.
9. **Reanudar.** Si el plan ya tiene tareas marcadas como hechas (`✅ Hecha`), continúa por la primera pendiente.

## Worktrees

**Regla:** el código se escribe siempre en un `git worktree`, no en el directorio donde está el repositorio original. Así el árbol original (con sus cambios ajenos pendientes) no se toca.

### Worktree principal (siempre existe)

Es el que integra todo el trabajo, resuelve conflictos, valida y de donde sale la PR.

- **Rama:** `<num>-<descripcion-kebab-case>` (2-5 palabras, minúsculas, sin acentos ni ñ, derivadas del título de la issue). Ejemplo: `12-recargar-datos-al-cambiar-restaurante`.
- **Ruta:** fuera del repositorio, junto a él: `../<nombre-del-repo>-worktrees/<num>-main` (cada worktree en su propio directorio).
- **Creación:**
  1. Comprueba si existe `development` (`git branch --list development` y `git ls-remote --heads origin development`). Si **no existe**, créala desde `main` sin cambiar de rama de trabajo: `git branch development main`. Si tampoco existe `main`, detente y pregunta qué rama base usar. Si existe y hay remoto, actualízala (`git fetch origin development`; avisa si no es fast-forward en vez de forzar).
  2. Si la rama ya existe (local o remota, `git branch -a --list "<num>-*"`) y ya tiene worktree (`git worktree list`), reutilízalo (reanudar). Si existe sin worktree: `git worktree add <ruta> <rama>`.
  3. Si no existe: `git worktree add -b <rama> <ruta> development`.
  4. Trabaja con `cd <ruta>` (o `git -C <ruta>`), instala dependencias (`npm install`) y confirma con `git branch --show-current`.
- Si git se niega por algún conflicto, detente y avisa en lugar de descartar nada.

### Varios agentes en la misma issue

Si se reparten tareas entre varios agentes (subagentes u otras sesiones), **cada agente trabaja en su propio worktree**, nunca dos agentes en el mismo directorio:

- **Rama y ruta por agente:** `<num>-<descripcion>-agente-<n>` en `../<nombre-del-repo>-worktrees/<num>-agente-<n>`, creada **desde la rama del worktree principal** (`git worktree add -b <rama-agente> <ruta> <rama-principal>`), para que parta del último estado integrado.
- **Reparto:** asigna tareas del plan a cada agente evitando que dos toquen los mismos archivos; respeta las dependencias entre tareas (una tarea que depende de otra espera a que esté integrada). Dile a cada agente su ruta de worktree, su rama y sus tareas.
- **Cada agente** sigue el bucle TDD por tarea completo (con commit por tarea) *dentro de su worktree*, y no hace `push` ni crea PR.
- **Integración en el worktree principal:** cuando un agente termina, el agente principal, desde su worktree, integra su rama (`git merge --no-ff <rama-agente>` o `cherry-pick` de sus commits). Resuelve ahí los conflictos, ejecuta `npm test` y `npx tsc --noEmit` tras cada integración y no sigue si algo está en rojo. Los agentes que aún trabajan pueden actualizar su rama con `git merge <rama-principal>`.
- **Marcar progreso en la issue** (paso 7 del bucle): lo hace solo el agente principal, tras integrar, para evitar pisar el comentario del plan.
- Con un solo agente, basta el worktree principal.

### Limpieza

Tras crear la PR, elimina los worktrees de agentes (`git worktree remove <ruta>`) y sus ramas locales ya integradas (`git branch -d`). Deja el worktree principal mientras la PR siga abierta y dilo al usuario, con su ruta. Nunca uses `--force` para borrar un worktree con cambios sin integrar: avisa.

## Bucle por tarea (en el orden del plan)

Para cada tarea pendiente (en el worktree del agente que la tiene asignada, o en el principal si trabaja uno solo), sigue **TDD estricto**:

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

Cuando todas las tareas estén hechas **e integradas en el worktree principal**, **no has terminado**. Recorre la sección 5 (Criterios de aceptación) del plan, verificando siempre sobre el código integrado del worktree principal:

1. Verifica cada criterio **de verdad**, con evidencia (test, comando, `curl`, comprobación manual). Leer el código no cuenta.
2. Si lo cumple, márcalo `- [x]` en el comentario del plan (mismo método `gh api -X PATCH`).
3. Si no lo cumple, corrige con el mismo ciclo TDD (test → arreglo → commit) y verifica de nuevo.
4. Si no se puede verificar en este entorno, dilo explícitamente y déjalo sin marcar.
5. Ejecuta la suite completa y `git status` por última vez.

## Dejar la PR preparada

Cuando todo esté verificado:

0. Desde el worktree principal, confirma que no quedan conflictos ni cambios sin commitear, que `npm test` y `npx tsc --noEmit` pasan y que la rama contiene todas las tareas.
1. `git push -u origin <rama-principal>` (autorizado por este paso de la skill; nunca `--force`).
2. Crea la PR contra **`development`** con `gh pr create --base development --head <rama-principal> --title "<título conventional commit>" --body-file <fichero-temporal>`. Si el usuario indicó otra base, úsala.
   - Cuerpo (en español): resumen del cambio, lista de tareas del plan, cómo se verificó (comandos y resultado), desviaciones respecto al plan, criterios pendientes si los hay, y `Closes #<num>` para enlazar la issue.
   - Termina el cuerpo con la línea de atribución que indique el sistema para PRs.
   - Si falla algo porque la rama `development` no existe en el remoto, avísalo en lugar de apuntar a otra base en silencio.
3. Si procede, déjala lista para revisión (no draft). **No hagas merge ni la apruebes**.
4. Comenta en la issue un enlace a la PR: `gh issue comment <num> --body "PR lista para revisión: <url>"`.

## Entrega al usuario

Resume en pocas líneas: la URL de la PR, la rama y el worktree principal (y los de agentes, si los hubo), la rama usada (y si hubo que crear `development`), tareas completadas y commits (`git log --oneline`), criterios verificados y cómo, desviaciones y criterios pendientes.
