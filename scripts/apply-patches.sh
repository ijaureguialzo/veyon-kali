#!/bin/bash
# apply-patches.sh — aplica los parches de patches/ sobre un workspace.
#
# Estrategia (misma que usa build-veyon-macos.sh):
#
#   1. git apply --check               → "aplicado"
#   2. git apply --reverse --check     → "ya aplicado" (el contenido ya está)
#   3. git apply --3way                → "fusionado" (el contexto se movió)
#
# Si la fusión a tres vías deja ficheros sin resolver, ese parche cuenta
# como fallido.  El script no aborta en el primer fallo: informa de todos
# los fallos al final para que el usuario pueda arreglarlos todos a la vez.
#
# Uso:
#   scripts/apply-patches.sh
#
# Entorno:
#   PATCH_DIR   directorio con los parches (por defecto: <proyecto>/patches)
#   WORK_DIR    workspace en el que aplicar (por defecto: directorio actual)
#
# Código de salida: 0 si todos los parches aplican, 1 si alguno falla o
# quedan conflictos sin resolver.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

PATCH_DIR="${PATCH_DIR:-$PROJECT_DIR/patches}"
WORK_DIR="${WORK_DIR:-$(pwd)}"

# La copia nueva tiene otros inodos/mtimes que el índice del checkout
# original; si no se refresca, "git apply --3way" aborta con "does not
# match index" y la fusión a tres vías nunca se intenta.
git -C "$WORK_DIR" update-index --refresh >/dev/null 2>&1 || true

total=0
failed=0
for patch in "$PATCH_DIR"/*.patch; do
    [ -e "$patch" ] || continue
    total=$((total + 1))
    name="$(basename "$patch")"
    if git -C "$WORK_DIR" apply --check "$patch" >/dev/null 2>&1; then
        git -C "$WORK_DIR" apply "$patch"
        echo "     aplicado  $name"
    elif git -C "$WORK_DIR" apply --reverse --check "$patch" >/dev/null 2>&1; then
        echo "     ya aplicado  $name"
    else
        echo "     fusionando  $name"
        if LC_ALL=C git -C "$WORK_DIR" apply --3way "$patch"; then
            echo "     fusionado  $name"
        else
            echo "     ERROR      $name" >&2
            failed=$((failed + 1))
        fi
    fi
done

# Barrida final: ningún fichero debe quedar con conflictos sin resolver.
# Puede pasar que un parche "aplicado" deje otro parche posterior en un
# estado roto; la barrida detecta esos casos.
conflicted="$(git -C "$WORK_DIR" diff --name-only --diff-filter=U)"
if [ -n "$conflicted" ]; then
    echo "     ERROR      quedan conflictos sin resolver:" >&2
    echo "$conflicted" | sed 's/^/        /' >&2
    conflicted_any=1
else
    conflicted_any=0
fi

if [ "$failed" -gt 0 ] || [ "$conflicted_any" -gt 0 ]; then
    echo "── resumen: $total parches procesados, $failed con error" >&2
    exit 1
fi

echo "── resumen: $total/$total parches aplican"
