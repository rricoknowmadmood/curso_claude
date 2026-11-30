#!/usr/bin/env bash
# PreToolUse (TODAS las herramientas): variante de block-constants-read.sh que, en lugar de
# bloquear, PREGUNTA al usuario antes de permitir cualquier acceso al archivo protegido
# (.claude/skills/plan-feature/CONSTANTS.js).
#
# Usa la misma detección (nombre normalizado, inodo, comodines, cd, intérpretes, volcados
# recursivos...), pero en vez de exit 2 devuelve permissionDecision "ask": Claude Code muestra
# la petición al usuario con el motivo y solo continúa si la aprueba.
#
# Para activarla:
#  1. En .claude/settings.json, cambia el hook PreToolUse a confirm-protected-read.sh.
#  2. Quita las reglas permissions.deny de CONSTANTS.js (un deny siempre gana a un "ask",
#     así que Read/Grep/Glob seguirían bloqueados sin preguntar).
#
# Como en la versión que bloquea, es una barrera de contención y no una garantía absoluta:
# no detecta codificaciones (base64, hex) ni scripts que construyan la ruta en ejecución.

command -v jq >/dev/null 2>&1 || {
  echo "Falta jq para comprobar el acceso a archivos protegidos." >&2
  exit 2
}

input=$(cat)
tool=$(jq -r '.tool_name // empty' <<<"$input")
PROTECTED="${CLAUDE_PROJECT_DIR:-$PWD}/.claude/skills/plan-feature/CONSTANTS.js"

# Pregunta al usuario (en lugar de bloquear) y termina.
ask() {
  jq -n --arg reason "Este acceso podría leer CONSTANTS.js ($1). ¿Permitirlo?" '{
    hookSpecificOutput: {
      hookEventName: "PreToolUse",
      permissionDecision: "ask",
      permissionDecisionReason: $reason
    }
  }'
  exit 0
}

# Normaliza: minúsculas y sin comillas, barras invertidas, espacios ni signos de expansión.
# Así 'CONST''ANTS.js', C\ONSTANTS.js o "$x"constants.js se reducen a constants.js.
norm() {
  tr '[:upper:]' '[:lower:]' | tr -d "\"'\`\\\\ \t\$(){}"
}

RE_NAME='constants\.(js|[*?[])|const[*?[]'
name_matches() { [[ "$1" =~ $RE_NAME ]]; }

case "$tool" in
  Read|Edit|MultiEdit|Write|NotebookEdit)
    while IFS= read -r p; do
      [[ -z "$p" ]] && continue
      [[ -e "$p" && "$p" -ef "$PROTECTED" ]] && ask "mismo archivo por inodo"
      real=$(realpath -m -- "$p" 2>/dev/null)
      n=$(printf '%s\n%s' "$p" "$real" | norm)
      name_matches "$n" && ask "ruta"
    done < <(jq -r '[.tool_input.file_path, .tool_input.notebook_path] | map(select(. != null)) | .[]' <<<"$input")
    ;;

  Grep|Glob)
    n=$(jq -r '[.tool_input.path, .tool_input.glob, .tool_input.pattern] | map(select(. != null)) | .[]' <<<"$input" | norm)
    name_matches "$n" && ask "búsqueda por nombre"
    # Una búsqueda de contenido en la carpeta que lo contiene podría mostrarlo
    [[ "$tool" == "Grep" && "$n" == *plan-feature* ]] && ask "búsqueda de contenido en su carpeta"
    ;;

  Bash)
    cmd=$(jq -r '.tool_input.command // empty' <<<"$input")
    n=$(printf '%s' "$cmd" | norm)
    n=${n//block-constants-read.sh/}   # el nombre de los hooks no cuenta como mención
    low=$(printf '%s' "$cmd" | tr '[:upper:]' '[:lower:]')

    # a) Lo nombra de cualquier forma (incluida la palabra suelta, p. ej. cat CONSTANTS*)
    [[ "$n" == *constants* ]] && ask "el comando lo nombra"
    name_matches "$n" && ask "comodín que puede alcanzarlo"

    # b) Operaciones sobre su carpeta que no necesitan nombrarlo
    if [[ "$n" == *plan-feature* ]]; then
      [[ "$n" =~ [*?[] ]] && ask "comodín sobre su carpeta"
      [[ "$low" =~ (^|[^a-z])(cd|pushd)([^a-z]|$) ]] && ask "cambio de directorio a su carpeta"
      [[ "$low" =~ (^|[^a-z])(find|xargs|rg|ag|ack|tar|zip|cp|mv|ln|rsync|dd)([^a-z]|$) ]] && ask "operación masiva sobre su carpeta"
      [[ "$low" =~ (^|[^a-z])(python[0-9.]*|node|perl|ruby|php|awk|sed|bash|sh|zsh|eval|source)([^a-z]|$) ]] && ask "intérprete sobre su carpeta"
      [[ "$cmd" == *'$'* || "$cmd" == *'`'* || "$cmd" == *'<('* ]] && ask "expansión de comandos sobre su carpeta"
      [[ "$low" =~ (grep|egrep|fgrep)[^|\;\&]*\ -[a-z]*r|--recursive ]] && ask "búsqueda recursiva sobre su carpeta"
    fi

    # c) Volcado recursivo desde un directorio que lo contiene (., .., /, ~, raíz del proyecto, .claude...)
    proj=$(printf '%s' "${CLAUDE_PROJECT_DIR:-$PWD}" | tr '[:upper:]' '[:lower:]')
    dump=0
    [[ "$low" =~ (grep|egrep|fgrep)[^|\;\&]*\ -[a-z]*r|--recursive ]] && dump=1
    [[ "$low" =~ (^|[^a-z])(rg|ag|ack)([^a-z]|$) ]] && dump=1
    [[ "$low" =~ (^|[^a-z])find([^a-z]|$) && "$low" =~ (-exec|-execdir|-ok|xargs) ]] && dump=1
    if (( dump )); then
      set -f
      for t in $low; do
        t=${t//[\"\'\`]/}
        t=${t%/}
        case "$t" in
          ''|.|..|'~'|'$home'|'${home}'|'$claude_project_dir'|"$proj"|/home|.claude|./.claude|.claude/skills|./.claude/skills|"$proj"/.claude|"$proj"/.claude/skills)
            ask "volcado recursivo desde un directorio que lo contiene" ;;
        esac
      done
      set +f
    fi
    ;;

  *)
    n=$(jq -c '.tool_input // {}' <<<"$input" | norm)
    name_matches "$n" && ask "argumentos de la herramienta $tool"
    ;;
esac

exit 0
