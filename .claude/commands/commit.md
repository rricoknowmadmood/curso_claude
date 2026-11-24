---
description: Crea un commit con mensaje siguiendo la especificación Conventional Commits
allowed-tools: Bash(git status:*), Bash(git diff:*), Bash(git log:*), Bash(git add:*), Bash(git commit:*)
argument-hint: [contexto opcional sobre el cambio]
---

## Contexto

- Estado actual: !`git status --short`
- Cambios en staging: !`git diff --cached`
- Cambios sin stage: !`git diff`
- Commits recientes (para ver el estilo): !`git log --oneline -10`

## Tarea

Crea un commit siguiendo la especificación **Conventional Commits 1.0.0**. Contexto adicional del usuario: $ARGUMENTS

### Formato

```
<tipo>[ámbito opcional][!]: <descripción>

[cuerpo opcional]

[pie(s) opcional(es)]
```

### Tipos permitidos

- `feat`: nueva funcionalidad (SemVer MINOR)
- `fix`: corrección de un error (SemVer PATCH)
- `docs`: solo documentación
- `style`: formato, sin cambio de lógica (espacios, comas, etc.)
- `refactor`: cambio de código que no corrige ni añade funcionalidad
- `perf`: mejora de rendimiento
- `test`: añadir o corregir tests
- `build`: sistema de build o dependencias
- `ci`: configuración de integración continua
- `chore`: tareas de mantenimiento que no tocan src ni tests
- `revert`: revierte un commit anterior

### Reglas

1. Descripción en imperativo, minúscula inicial, sin punto final, máximo 72 caracteres en la primera línea.
2. El ámbito (opcional) va entre paréntesis y nombra la zona afectada, p. ej. `api`, `web-admin`, `web-empleados`, `web-clientes`, `web-shared`, `orders`, `auth`.
3. Cuerpo separado por una línea en blanco; explica el **qué y el porqué**, no el cómo.
4. Cambio incompatible (breaking change): añade `!` tras el tipo/ámbito y/o un pie `BREAKING CHANGE: <descripción>`.
5. Referencias a issues en el pie, p. ej. `Closes #123`.
6. Un commit = un cambio lógico. Si los cambios mezclan propósitos distintos, propón dividirlos en varios commits.
7. Escribe el mensaje en español, salvo que los commits recientes estén en inglés (en ese caso, sigue ese idioma). Los tipos siempre en inglés.

### Pasos

1. Analiza los cambios mostrados arriba. Si no hay nada en staging, decide qué archivos añadir con `git add` (nunca añadas secretos como `.env`, credenciales o `*.db`).
2. Si no hay ningún cambio, avisa y detente.
3. Elige el tipo y ámbito que mejor describan el cambio.
4. Redacta el mensaje y crea el commit con `git commit` (usa un HEREDOC para mensajes multilínea).
5. No hagas `git push` ni `--amend` salvo que el usuario lo pida.
6. Muestra el mensaje final del commit y el resultado de `git status`.
