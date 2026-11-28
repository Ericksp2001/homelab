#!/usr/bin/env bash
# Respaldo con restic: dump de Postgres + datos de los servicios -> USB y (opcional) Backblaze B2.
#
# Termina con código distinto de 0 si CUALQUIER paso falla (dump, USB no montado, restic init,
# backup o forget), para que systemd marque homelab-backup.service como "failed".
# Si HEALTHCHECK_URL está definido, avisa a Uptime Kuma (monitor tipo Push) del resultado.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENV_FILE="$REPO_DIR/stacks/backup/.env"

if [ ! -f "$ENV_FILE" ]; then
  echo "Falta $ENV_FILE (copia .env.example y complétalo)" >&2
  exit 1
fi

set -a
# shellcheck disable=SC1090
source "$ENV_FILE"
set +a

FAILURES=()

fail() {
  echo "!! $1" >&2
  FAILURES+=("$1")
}

# Avisa a Uptime Kuma. Nunca hace fallar el script por sí mismo.
notify() {
  local status="$1" msg="$2"
  [ -n "${HEALTHCHECK_URL:-}" ] || return 0
  curl -fsS -m 15 --retry 2 -G "$HEALTHCHECK_URL" \
    --data-urlencode "status=$status" --data-urlencode "msg=$msg" >/dev/null \
    || echo "!! No se pudo avisar a HEALTHCHECK_URL" >&2
}

DUMP_DIR="$DATA_DIR/_dumps"
mkdir -p "$DUMP_DIR"

echo "==> Dump de la base de datos de Nextcloud"
if docker ps --format '{{.Names}}' | grep -q '^nextcloud-db$'; then
  if docker exec nextcloud-db pg_dump -U nextcloud -d nextcloud | gzip > "$DUMP_DIR/nextcloud.sql.gz.tmp"; then
    mv "$DUMP_DIR/nextcloud.sql.gz.tmp" "$DUMP_DIR/nextcloud.sql.gz"
  else
    rm -f "$DUMP_DIR/nextcloud.sql.gz.tmp"
    fail "Falló el dump de Postgres (se respalda el dump anterior, si existe)"
  fi
else
  echo "   (nextcloud-db no está corriendo, se omite)"
fi

# Se excluye el directorio crudo de Postgres: se respalda vía el dump (consistente).
# Cache y logs no hacen falta.
EXCLUDES=(
  --exclude "$DATA_DIR/nextcloud/db"
  --exclude "$DATA_DIR/adguard/work/data/querylog.json*"
  --exclude "*.log"
)

# Devuelve 0 solo si init (si hace falta), backup y forget terminan bien.
# Ojo: esta función se llama dentro de un `if`, donde bash ignora `set -e`;
# por eso cada comando comprueba su propio código de salida.
backup_to() {
  local repo="$1" rc=0
  echo "==> Respaldando hacia: $repo"
  export RESTIC_REPOSITORY="$repo"

  if ! restic cat config >/dev/null 2>&1; then
    echo "   Inicializando repositorio"
    restic init || { echo "   restic init falló" >&2; return 1; }
  fi

  restic backup "$DATA_DIR" "${EXCLUDES[@]}" --tag homelab || rc=$?
  if [ "$rc" -eq 3 ]; then
    # Snapshot creado pero incompleto: hubo archivos que no se pudieron leer (suele ser permisos).
    echo "   restic backup: snapshot INCOMPLETO (archivos sin leer, revisa permisos)" >&2
    return 1
  elif [ "$rc" -ne 0 ]; then
    echo "   restic backup falló (código $rc)" >&2
    return 1
  fi

  # Solo se purgan snapshots viejos tras un respaldo completo.
  restic forget --prune --tag homelab \
    --keep-daily "${KEEP_DAILY:-7}" \
    --keep-weekly "${KEEP_WEEKLY:-4}" \
    --keep-monthly "${KEEP_MONTHLY:-6}" \
    || { echo "   restic forget/prune falló" >&2; return 1; }
}

DESTINOS=0

# USB local
if [ -n "${RESTIC_REPO_LOCAL:-}" ]; then
  DESTINOS=$((DESTINOS + 1))
  if mountpoint -q "$(dirname "$RESTIC_REPO_LOCAL")" || [ -d "$RESTIC_REPO_LOCAL" ]; then
    backup_to "$RESTIC_REPO_LOCAL" || fail "Falló el respaldo local ($RESTIC_REPO_LOCAL)"
  else
    fail "El disco USB no está montado: no se hizo el respaldo local"
  fi
fi

# Backblaze B2
if [ -n "${RESTIC_REPO_B2:-}" ]; then
  DESTINOS=$((DESTINOS + 1))
  if [ -z "${B2_ACCOUNT_ID:-}" ] || [ -z "${B2_ACCOUNT_KEY:-}" ]; then
    fail "RESTIC_REPO_B2 está definido pero faltan B2_ACCOUNT_ID/B2_ACCOUNT_KEY"
  else
    export B2_ACCOUNT_ID B2_ACCOUNT_KEY
    backup_to "$RESTIC_REPO_B2" || fail "Falló el respaldo a B2 ($RESTIC_REPO_B2)"
  fi
fi

if [ "$DESTINOS" -eq 0 ]; then
  fail "No hay ningún destino configurado (RESTIC_REPO_LOCAL / RESTIC_REPO_B2)"
fi

if [ "${#FAILURES[@]}" -gt 0 ]; then
  echo "==> Respaldo con ERRORES: $(date -Is)" >&2
  printf '   - %s\n' "${FAILURES[@]}" >&2
  notify down "${#FAILURES[@]} error(es): ${FAILURES[0]}"
  exit 1
fi

echo "==> Respaldo terminado: $(date -Is)"
notify up "OK"
