#!/usr/bin/env bash
# Restaura los datos desde un repositorio restic.
# Uso: ./scripts/restore.sh <repositorio> [snapshot]
#   ej: ./scripts/restore.sh /mnt/backup/restic latest
#       ./scripts/restore.sh b2:mi-bucket:homelab latest
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
[ $# -ge 1 ] || { sed -n '2,6p' "$0"; exit 1; }

set -a
# shellcheck disable=SC1091
source "$REPO_DIR/stacks/backup/.env"
set +a

export RESTIC_REPOSITORY="$1"
SNAPSHOT="${2:-latest}"

echo "Se restaurará '$SNAPSHOT' desde $RESTIC_REPOSITORY hacia / (rutas originales)."
echo "Detén los stacks antes: make down"
read -r -p "¿Continuar? [s/N] " ok
[ "$ok" = "s" ] || exit 0

sudo -E restic restore "$SNAPSHOT" --target / --tag homelab

cat <<EOF

Datos restaurados en $DATA_DIR.
Base de datos de Nextcloud: levanta solo la DB y carga el dump:
  make up-nextcloud   # (o: docker compose -f stacks/nextcloud/compose.yaml up -d db)
  gunzip -c $DATA_DIR/_dumps/nextcloud.sql.gz | docker exec -i nextcloud-db psql -U nextcloud -d nextcloud
Luego: make up
EOF
