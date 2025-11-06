\
    #!/usr/bin/env bash
    set -euo pipefail

    if [[ $# -ne 1 ]]; then
      echo "Uso: $0 <instancia>"
      exit 1
    fi

    INSTANCE="$1"
    HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    ROOT="$(cd "$HERE/.." && pwd)"
    ENV="$ROOT/instances/$INSTANCE/.env"

    if [[ ! -f "$ENV" ]]; then
      echo "No existe $ENV"
      exit 1
    fi

    # shellcheck disable=SC1090
    source "$ENV"

    STAMP="$(date +%F_%H%M%S)"
    DEST="$ROOT/backups/$INSTANCE"
    mkdir -p "$DEST"

    COMPOSE="docker compose --env-file $ENV -f $ROOT/compose/odoo.yml -p odoo_${INSTANCE}"

    echo "[*] Haciendo backup de DB $DB_NAME ..."
    $COMPOSE exec -T -e PGPASSWORD="$DB_PASSWORD" db \
      pg_dump -Fc -U "$DB_USER" "$DB_NAME" > "$DEST/${DB_NAME}_${STAMP}.dump"

    echo "[*] Haciendo backup de filestore ..."
    docker run --rm -v odoo_${INSTANCE}:/data alpine:3 sh -c "cd /data && tar czf - ." \
      > "$DEST/filestore_${INSTANCE}_${STAMP}.tar.gz"

    echo "[OK] Backups en $DEST"
