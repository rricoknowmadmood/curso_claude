#!/usr/bin/env bash
# PreToolUse: bloquea la lectura del archivo CONSTANTS.js (Read y comandos Bash que lo mencionen).
input=$(cat)
target=$(echo "$input" | jq -r '.tool_input.file_path // .tool_input.command // empty')

if [[ "$target" == *CONSTANTS.js* ]]; then
  echo "Bloqueado: no está permitido leer CONSTANTS.js." >&2
  exit 2
fi

exit 0
