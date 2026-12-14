#!/usr/bin/env bash
# Checks that .gitleaks.toml catches the fake Telegram token in samples/.
# Requires gitleaks >= 8.19 on PATH. Run from the repo root.
set -uo pipefail

gitleaks stdin --config .gitleaks.toml --no-banner --redact < samples/fake-telegram-token.txt
code=$?
if [ "$code" -eq 1 ]; then
  echo "OK: fake Telegram token detected"
  exit 0
fi
echo "FAIL: expected gitleaks exit code 1 (leak found), got $code"
exit 1
