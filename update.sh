#!/usr/bin/env bash
set -Eeuo pipefail
cd "$(dirname "$0")"
git pull --rebase --autostash || true
chmod +x scripts/setup_mod_bash.sh
bash scripts/setup_mod_bash.sh --force
echo "✅ update complete"
