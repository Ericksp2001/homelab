#!/usr/bin/env bash
# Empaqueta y cifra todos los .env en secrets.tar.gz.gpg (este SÍ se puede subir a Git).
# Uso: ./scripts/secrets.sh encrypt   |   ./scripts/secrets.sh decrypt
# La frase de contraseña guárdala FUERA del homelab (gestor de contraseñas en la nube, papel).
set -euo pipefail

cd "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="secrets.tar.gz.gpg"

case "${1:-}" in
  encrypt)
    mapfile -t files < <(find . -name '.env' -not -path './.git/*' | sort)
    [ ${#files[@]} -gt 0 ] || { echo "No hay archivos .env"; exit 1; }
    tar czf - "${files[@]}" | gpg --symmetric --cipher-algo AES256 --output "$OUT" --yes
    echo "Creado $OUT con ${#files[@]} archivos .env"
    ;;
  decrypt)
    [ -f "$OUT" ] || { echo "No existe $OUT"; exit 1; }
    gpg --decrypt "$OUT" | tar xzf -
    echo "Archivos .env restaurados"
    ;;
  *)
    sed -n '2,5p' "$0"; exit 1 ;;
esac
