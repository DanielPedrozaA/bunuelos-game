#!/bin/sh
# Captura dibujo.html como PNG con fondo transparente. Uso: sh art/libro/capturar.sh
C="${CHROME:-/c/Program Files/Google/Chrome/Application/chrome.exe}"
D="$(cd "$(dirname "$0")" && pwd -W 2>/dev/null || pwd)"
T="$(mktemp -d)"
for x in hojas:1024,614 tapa:1024,640 piezas:1024,1024; do
  n=${x%%:*}
  "$C" --headless=new --disable-gpu --hide-scrollbars --no-first-run --user-data-dir="$T" --default-background-color=00000000 \
    --force-device-scale-factor=1 --window-size=${x##*:} --screenshot="$D/libro_$n.png" "file:///$D/dibujo.html?que=$n" >/dev/null 2>&1
done
rm -rf "$T"
