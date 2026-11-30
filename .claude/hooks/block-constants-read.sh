#!/usr/bin/env bash
# PreToolUse (TODAS las herramientas): impide leer el archivo protegido de la skill plan-feature
# (.claude/skills/plan-feature/CONSTANTS.js) por cualquier vía razonable.
#
# Capas:
#  1. Herramientas de archivos (Read/Edit/Write/NotebookEdit): compara la ruta por nombre y por
#     inodo (-ef), así que también cae con rutas relativas, enlaces simbólicos y enlaces duros.
#  2. Grep/Glob: bloquea el nombre/comodines y las búsquedas de contenido en su carpeta.
#  3. Bash: bloquea cualquier comando que nombre el archivo (sin importar mayúsculas, comillas,
#     barras invertidas, espacios o concatenaciones), use comodines o `cd` sobre su carpeta, o
#     vuelque contenido de forma recursiva desde un directorio que lo contiene.
#  4. Resto de herramientas (MCP, Agent...): bloquea si el nombre aparece en sus argumentos.
#
# Es una barrera de contención, no una garantía absoluta: no puede detectar codificaciones
# (base64, hex) ni scripts que construyan la ruta en tiempo de ejecución. Se complementa con las
# reglas permissions.deny de settings.json, .gitignore y, si se necesita blindaje total,
# permisos del sistema de archivos (chmod 000) o sacar el archivo del repositorio.

command -v jq >/dev/null 2>&1 || {
  echo "Bloqueado: falta jq para comprobar el acceso a archivos protegidos." >&2
  exit 2
}

input=$(cat)
tool=$(jq -r '.tool_name // empty' <<<"$input")
PROTECTED="${CLAUDE_PROJECT_DIR:-$PWD}/.claude/skills/plan-feature/CONSTANTS.js"

deny() {
  echo "Bloqueado: no está permitido leer CONSTANTS.js ($1)." >&2
  exit 2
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
      [[ -e "$p" && "$p" -ef "$PROTECTED" ]] && deny "mismo archivo por inodo"
      real=$(realpath -m -- "$p" 2>/dev/null)
      n=$(printf '%s\n%s' "$p" "$real" | norm)
      name_matches "$n" && deny "ruta"
    done < <(jq -r '[.tool_input.file_path, .tool_input.notebook_path] | map(select(. != null)) | .[]' <<<"$input")
    ;;

  Grep|Glob)
    n=$(jq -r '[.tool_input.path, .tool_input.glob, .tool_input.pattern] | map(select(. != null)) | .[]' <<<"$input" | norm)
    name_matches "$n" && deny "búsqueda por nombre"
    # Una búsqueda de contenido en la carpeta que lo contiene podría filtrarlo
    [[ "$tool" == "Grep" && "$n" == *plan-feature* ]] && deny "búsqueda de contenido en su carpeta"
    ;;

  Bash)
    cmd=$(jq -r '.tool_input.command // empty' <<<"$input")
    n=$(printf '%s' "$cmd" | norm)
    n=${n//block-constants-read.sh/}   # el nombre de este hook no cuenta como mención
    low=$(printf '%s' "$cmd" | tr '[:upper:]' '[:lower:]')

    # a) Lo nombra de cualquier forma (incluida la palabra suelta, p. ej. cat CONSTANTS*)
    [[ "$n" == *constants* ]] && deny "el comando lo nombra"
    name_matches "$n" && deny "comodín que puede alcanzarlo"

    # b) Operaciones sobre su carpeta que no necesitan nombrarlo
    if [[ "$n" == *plan-feature* ]]; then
      [[ "$n" =~ [*?[] ]] && deny "comodín sobre su carpeta"
      [[ "$low" =~ (^|[^a-z])(cd|pushd)([^a-z]|$) ]] && deny "cambio de directorio a su carpeta"
      [[ "$low" =~ (^|[^a-z])(find|xargs|rg|ag|ack|tar|zip|cp|mv|ln|rsync|dd)([^a-z]|$) ]] && deny "operación masiva sobre su carpeta"
      [[ "$low" =~ (^|[^a-z])(python[0-9.]*|node|perl|ruby|php|awk|sed|bash|sh|zsh|eval|source)([^a-z]|$) ]] && deny "intérprete sobre su carpeta"
      [[ "$cmd" == *'$'* || "$cmd" == *'`'* || "$cmd" == *'<('* ]] && deny "expansión de comandos sobre su carpeta"
      [[ "$low" =~ (grep|egrep|fgrep)[^|\;\&]*\ -[a-z]*r|--recursive ]] && deny "búsqueda recursiva sobre su carpeta"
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
            deny "volcado recursivo desde un directorio que lo contiene; usa la herramienta Grep sobre rutas concretas" ;;
        esac
      done
      set +f
    fi
    ;;

  *)
    n=$(jq -c '.tool_input // {}' <<<"$input" | norm)
    name_matches "$n" && deny "argumentos de la herramienta $tool"
    ;;
esac

exit 0
