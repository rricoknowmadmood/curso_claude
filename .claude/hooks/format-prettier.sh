#!/usr/bin/env bash
# PostToolUse: formatea con prettier el archivo que acaba de modificar el agente.
input=$(cat)
file=$(echo "$input" | jq -r '.tool_input.file_path // empty')

[[ -z "$file" || ! -f "$file" ]] && exit 0

case "$file" in
  *.ts|*.js|*.json|*.html|*.css|*.scss|*.md) ;;
  *) exit 0 ;;
esac

cd "${CLAUDE_PROJECT_DIR:-.}" || exit 0
npx --no-install prettier --write "$file" >/dev/null 2>&1

exit 0
