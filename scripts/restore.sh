\
    #!/usr/bin/env bash
    set -euo pipefail

    if [[ $# -ne 3 ]]; then
      echo "Uso: $0 <instancia> <archivo_dump.pg> <archivo_filestore.tar.gz>"
      exit 1
    fi

    INSTANCE="$1"
    DUMP_FILE="$2"
    FILESTORE_TGZ="$3"

    HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    ROOT="$(cd "$HERE/.." && pwd)"
    ENV="$ROOT/instances/$INSTANCE/.env"

    if [[ ! -f "$ENV" ]]; then
      echo "No existe $ENV"
      exit 1
    fi
    if [[ ! -f "$DUMP_FILE" ]]; then
      echo "No existe dump: $DUMP_FILE"
      exit 1
    fi
    if [[ ! -f "$FILESTORE_TGZ" ]]; then
      echo "No existe filestore: $FILESTORE_TGZ"
      exit 1
    fi

    # shellcheck disable=SC1090
    source "$ENV"

    COMPOSE="docker compose --env-file $ENV -f $ROOT/compose/odoo.yml -p odoo_${INSTANCE}"

    echo "[*] Deteniendo servicio Odoo ..."
    $COMPOSE stop odoo

    echo "[*] Restaurando base de datos $DB_NAME ..."
    $COMPOSE exec -T -e PGPASSWORD="$DB_PASSWORD" db \
      dropdb -U "$DB_USER" --if-exists "$DB_NAME"
    $COMPOSE exec -T -e PGPASSWORD="$DB_PASSWORD" db \
      createdb -U "$DB_USER" "$DB_NAME"
    cat "$DUMP_FILE" | $COMPOSE exec -T -e PGPASSWORD="$DB_PASSWORD" db \
      pg_restore -U "$DB_USER" -d "$DB_NAME" --verbose

    echo "[*] Restaurando filestore ..."
    # Vaciar volumen y extraer nuevo contenido
    docker run --rm -v odoo_${INSTANCE}:/data alpine:3 sh -c "rm -rf /data/*"
    cat "$FILESTORE_TGZ" | docker run --rm -i -v odoo_${INSTANCE}:/data alpine:3 sh -c "cd /data && tar xzf -"

    echo "[*] Iniciando servicio Odoo ..."
    $COMPOSE up -d odoo

    echo "[OK] Restauración completada para $INSTANCE"
