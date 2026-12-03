#!/usr/bin/env bash
# Stops a release before building when the APK would be signed with the debug
# key or would point at a local API (10.0.2.2 only exists inside the emulator).
# Reads KEYSTORE_BASE64, KEYSTORE_PASSWORD, KEY_ALIAS, KEY_PASSWORD and
# API_BASE_URL from the environment. Exit 0 when everything is there.
set -u

status=0
for name in KEYSTORE_BASE64 KEYSTORE_PASSWORD KEY_ALIAS KEY_PASSWORD; do
  if [ -z "${!name:-}" ]; then
    echo "::error::Falta el secreto ANDROID_${name}: no se publica un APK firmado con la llave de depuración."
    status=1
  fi
done

url="${API_BASE_URL:-}"
case "$url" in
  https://10.0.2.2* | https://localhost* | https://127.0.0.1* | https://\[::1\]*)
    echo "::error::vars.API_BASE_URL apunta a una dirección local ($url)."
    status=1
    ;;
  https://?*) ;;
  *)
    echo "::error::vars.API_BASE_URL debe ser una URL https pública (hoy: '$url')."
    status=1
    ;;
esac

exit "$status"
