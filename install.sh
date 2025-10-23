#!/usr/bin/env bash
set -Eeuo pipefail
cd "$(dirname "$0")"

# Optional flags pass-through to setup_mod_bash.sh
FLAGS=("$@")
if ! command -v bash >/dev/null 2>&1; then
  echo "bash not found" >&2; exit 1
fi

# Ensure executable
chmod +x scripts/setup_mod_bash.sh

# Run the modularizer (overwrite + optional installs)
bash scripts/setup_mod_bash.sh "${FLAGS[@]}"

echo "✅ install complete"
