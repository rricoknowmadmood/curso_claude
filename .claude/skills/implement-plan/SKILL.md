---
name: implement-plan
description: Implementa un plan generado con plan-feature (carpeta plans/), tarea por tarea con TDD estricto, marcando cada tarea como hecha y haciendo un commit por tarea, hasta cumplir todos los criterios de aceptación. Úsala cuando el usuario pida implementar, ejecutar o desarrollar un plan.
argument-hint: <ruta del plan, p. ej. plans/2026-11-24-sin-issue-login-registro-jwt.md>
---

# implement-plan

Implementa el plan indicado en `$ARGUMENTS`. El plan es la fuente de verdad: sus tareas, su orden y sus criterios de aceptación.

## Antes de empezar

1. **Lee el plan completo** (si no se indica ruta, o no existe, pide la ruta; puedes listar `plans/`). Lee también `CLAUDE.md`.
2. **Dudas abiertas (sección 6).** Si hay dudas sin respuesta, no pares: usa la *propuesta por defecto* de cada una y dilo en una línea al empezar. Solo pregunta si una duda bloquea de verdad (cambia de qué tareas depende todo lo demás).
3. **Estado del repositorio.** Ejecuta `git status`.
   - Si no es un repositorio git, avisa y detente.
   - Si hay cambios ajenos al plan, no los toques ni los metas en tus commits (añade siempre archivos concretos, nunca `git add .` ni `-A`).
   - No hagas `push`, ni `--amend`, ni `reset --hard`.
4. **Rama de trabajo.** Nunca implementes sobre `main` ni sobre `development`. La rama sale de `development`:
   - **Nombre de la rama:** el nombre del archivo del plan sin la fecha inicial y sin `.md`. Ejemplo: `plans/2026-11-24-sin-issue-login-registro-jwt.md` → `sin-issue-login-registro-jwt`.
   - **Si la rama ya existe** (local o remota), cámbiate a ella y continúa (reanudar); no la recrees.
   - **Si no existe:**
     1. Comprueba si existe `development` (`git branch --list development` y `git ls-remote --heads origin development` si hay remoto).
     2. Si `development` **no existe**, créala desde `main` primero: `git switch main && git switch -c development`. Si tampoco existe `main`, detente y pregunta qué rama base usar.
     3. Si existe, cámbiate a ella (y, si hay remoto, actualízala con `git pull --ff-only`; si falla, avisa en vez de forzar).
     4. Crea la rama del plan desde `development`: `git switch -c <nombre-de-la-rama>`.
   - Los cambios sin commitear que ya tengas (por ejemplo, el propio plan si aún no está versionado) viajan contigo al cambiar de rama; si git se niega a cambiar por conflicto, detente y avisa en lugar de descartar nada.
   - Confirma la rama activa con `git branch --show-current` antes de empezar la primera tarea.
5. **Línea base.** Ejecuta la suite de tests existente (`npm test`) y anota qué falla *antes* de tocar nada, para no confundir fallos previos con los tuyos.
6. **Reanudar.** Si hay tareas ya marcadas como hechas, continúa por la primera pendiente.

## Bucle por tarea (en el orden del plan)

Para cada tarea pendiente, sigue **TDD estricto**, sin saltarte ningún paso:

1. **Rojo.** Escribe *solo* el test de la tarea (el del plan, adaptado si hace falta a la realidad del código). Ejecútalo y **comprueba que falla, y por la razón esperada** (no por un error de sintaxis o de import ajeno). Si pasa a la primera, el test no prueba nada: corrígelo antes de seguir.
2. **Verde.** Escribe el código **mínimo** para que ese test pase. No añadas nada que el test no exija. Ejecuta el test y comprueba que pasa.
3. **Refactor.** Aplica el refactor indicado en el plan (o ninguno si no procede), con los tests en verde.
4. **Regresión.** Ejecuta la suite completa del paquete afectado (y `npx tsc --noEmit` si es TypeScript de la API). Todo debe estar en verde. Si rompes algo, arréglalo antes de continuar.
5. **Tareas sin test automático** (p. ej. frontend sin infraestructura de tests): ejecuta la verificación manual que describe la tarea, de verdad (compilar, arrancar, comprobar el comportamiento) y deja constancia de lo comprobado. No inventes una suite de tests nueva.
6. **Marcar la tarea en el plan.** Cambia su línea `**Estado:**` a `✅ Hecha` (si la tarea no tiene esa línea, añádela justo bajo su título `### Tarea N`).
7. **Commit de la tarea.** Añade **solo los archivos de tests y código de esa tarea** y haz un commit:
   - Formato Conventional Commits en español: `<tipo>(<ámbito>): <descripción>` (`feat`, `fix`, `test`, `refactor`, `docs`, `chore`…), con un cuerpo breve si aporta, y la referencia a la tarea ("Tarea N del plan <nombre-del-plan>").
   - Termina el mensaje con las líneas de atribución que indique el sistema.
   - El archivo del plan **no** entra en el commit de la tarea (ver "Cierre").
   - Comprueba con `git status` que no quedan cambios de esa tarea sin commitear.

Si una tarea resulta mayor de lo previsto o el plan es incorrecto (ruta inexistente, API distinta a la supuesta), **no improvises en silencio**: haz el ajuste mínimo, anótalo en la sección 6 del plan como "Desviación" (qué cambió y por qué) y continúa.

Si algo te bloquea de verdad (el test no se puede hacer pasar sin cambiar el diseño, o falta una decisión del usuario), detente, explica el bloqueo y pregunta. No marques como hecha una tarea que no lo está.

## Cierre: criterios de aceptación

Cuando todas las tareas estén hechas, **no has terminado**. Recorre la sección 5 (Criterios de aceptación) uno a uno:

1. Verifica cada criterio **de verdad**, con evidencia: ejecuta el test, el comando, la petición `curl` o la comprobación manual que lo demuestre. Leer el código no cuenta como verificación.
2. Si lo cumple, cámbialo de `- [ ]` a `- [x]` **en ese momento** (no todos al final).
3. Si no lo cumple, corrige el código siguiendo el mismo ciclo TDD (test que lo demuestre → arreglo → commit), y vuelve a verificarlo.
4. Si un criterio no se puede verificar en este entorno (p. ej. exige un navegador y no hay), dilo explícitamente y déjalo sin marcar; no lo des por bueno.
5. Repite hasta que todos estén `[x]`, salvo los imposibles de verificar que hayas declarado.

Al final:
- Pon el campo `Estado` de los metadatos del plan en `Implementado` (o `Implementado con criterios pendientes` si quedó alguno).
- Haz un último commit con **solo el archivo del plan** actualizado: `docs(plans): marcar plan <nombre> como implementado`.
- Ejecuta la suite completa y `git status` por última vez.

## Entrega al usuario

Resume en pocas líneas: la rama usada (y si hubo que crear `development`), tareas completadas y sus commits (`git log --oneline`), criterios verificados y cómo, desviaciones respecto al plan, y cualquier criterio pendiente. No hagas `push` ni abras PR salvo que el usuario lo pida.
