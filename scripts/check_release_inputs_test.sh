#!/usr/bin/env bash
# Tests for check_release_inputs.sh. Run: bash scripts/check_release_inputs_test.sh
set -u
here="$(cd "$(dirname "$0")" && pwd)"
failures=0

run() {
  env -i PATH="$PATH" "$@" bash "$here/check_release_inputs.sh" >/dev/null 2>&1
}

expect() {
  local want="$1" label="$2"
  shift 2
  run "$@"
  local got=$?
  if [ "$got" -eq "$want" ]; then
    echo "ok   $label"
  else
    echo "FAIL $label (exit $got, expected $want)"
    failures=$((failures + 1))
  fi
}

KEYS=(KEYSTORE_BASE64=a KEYSTORE_PASSWORD=b KEY_ALIAS=c KEY_PASSWORD=d)

expect 0 "all secrets and a public https URL" "${KEYS[@]}" API_BASE_URL=https://api.bookia.mx/api
expect 1 "no signing secrets (debug key)" API_BASE_URL=https://api.bookia.mx/api
expect 1 "one signing secret missing" KEYSTORE_BASE64=a KEYSTORE_PASSWORD=b KEY_ALIAS=c API_BASE_URL=https://api.bookia.mx/api
expect 1 "empty API URL" "${KEYS[@]}"
expect 1 "emulator URL over http" "${KEYS[@]}" API_BASE_URL=http://10.0.2.2:4000/api
expect 1 "emulator URL over https" "${KEYS[@]}" API_BASE_URL=https://10.0.2.2:4000/api
expect 1 "localhost" "${KEYS[@]}" API_BASE_URL=https://localhost:4000/api
expect 1 "plain http public URL" "${KEYS[@]}" API_BASE_URL=http://api.bookia.mx/api

if [ "$failures" -gt 0 ]; then
  echo "$failures test(s) failed"
  exit 1
fi
echo "All release input checks passed"
