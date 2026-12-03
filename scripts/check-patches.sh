#!/bin/bash
# check-patches.sh — verifica que los parches de patches/ aplican sobre el
# checkout upstream fijado (VEYON_VERSION en .env).
#
# Es el control rápido del sistema de parcheo: copia el checkout en un
# workspace temporal, aplica todos los parches con la misma estrategia que
# build-veyon-macos.sh (scripts/apply-patches.sh) y reporta el resultado.
# Útil antes de una compilación larga o al actualizar la versión del
# upstream para ver de un vistazo qué parches hay que actualizar.
#
# No accede a la red: lo que verifica es el checkout local tal cual está
# (usa scripts/veyon-source.sh path para localizarlo).
#
# Uso:
#   scripts/check-patches.sh [--keep]
#
#   --keep   deja el workspace temporal en disco (lo imprime al final)
#
# Código de salida: 0 si todos los parches aplican, 1 en caso contrario.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

KEEP=0
for arg in "$@"; do
    case "$arg" in
        --keep) KEEP=1 ;;
        *) echo "Opción desconocida: $arg" >&2; exit 2 ;;
    esac
done

SOURCE_DIR="$(bash "$SCRIPT_DIR/veyon-source.sh" path)"
if [ ! -d "$SOURCE_DIR" ]; then
    echo "ERROR: no se encuentra el checkout upstream en $SOURCE_DIR" >&2
    exit 1
fi

PATCH_DIR="${PATCH_DIR:-$PROJECT_DIR/patches}"
WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/veyon-patch-check.XXXXXX")"
trap 'if [ "$KEEP" -eq 0 ]; then rm -rf "$WORK_DIR"; fi' EXIT

VERSION="$(git -C "$SOURCE_DIR" describe --tags --exact-match HEAD 2>/dev/null || true)"
HEAD="$(git -C "$SOURCE_DIR" rev-parse --short HEAD 2>/dev/null || echo desconocido)"

echo "── verificar parches ──"
echo "    upstream : $SOURCE_DIR"
if [ -n "$VERSION" ]; then
    echo "    versión  : $VERSION"
fi
echo "    HEAD     : $HEAD"
echo

cp -a "$SOURCE_DIR/." "$WORK_DIR/"

status=0
PATCH_DIR="$PATCH_DIR" WORK_DIR="$WORK_DIR" bash "$SCRIPT_DIR/apply-patches.sh" || status=$?

echo
if [ "$status" -eq 0 ]; then
    echo "── OK: los parches aplican sobre ${VERSION:-$HEAD} ──"
else
    echo "── FALLO: los parches no aplican tal cual sobre ${VERSION:-$HEAD} ──" >&2
    echo "    corrige o regenera los parches que fallan (ver scripts/regen-*.sh)." >&2
fi

if [ "$KEEP" -eq 1 ]; then
    echo "    workspace conservado: $WORK_DIR"
fi

exit "$status"
