\
    #!/usr/bin/env bash
    set -euo pipefail

    if [[ $# -lt 1 ]]; then
      echo "Uso: $0 <instancia> [odoo_version]"
      exit 1
    fi

    INSTANCE="$1"
    ODOO_VERSION="${2:-17.0}"

    HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    ROOT="$(cd "$HERE/.." && pwd)"

    TEMPLATE="$ROOT/templates/.env.template"
    TARGET_DIR="$ROOT/instances/$INSTANCE"
    TARGET_ENV="$TARGET_DIR/.env"

    mkdir -p "$TARGET_DIR/addons"

    # Generar contraseñas aleatorias
    randhex() {
      if command -v openssl >/dev/null 2>&1; then
        openssl rand -hex 16
      else
        # fallback: 32 chars alfanuméricos
        tr -dc 'A-Za-z0-9' </dev/urandom | head -c 32
      fi
    }

    DB_PASS="$(randhex)"
    ADMIN_PASS="$(randhex)"

    # Construir .env
    sed -e "s/__INSTANCE__/${INSTANCE}/g" \
        -e "s/__RANDOM_DB_PASSWORD__/${DB_PASS}/g" \
        -e "s/__RANDOM_ADMIN_PASSWORD__/${ADMIN_PASS}/g" \
        "$TEMPLATE" > "$TARGET_ENV"

    # Ajustar versión de Odoo
    sed -i.bak "s/^ODOO_VERSION=.*/ODOO_VERSION=${ODOO_VERSION}/" "$TARGET_ENV" && rm -f "$TARGET_ENV.bak"

    echo "Instancia creada en: $TARGET_DIR"
    echo "Edita FQDN si corresponde y luego ejecuta:"
    echo "  make up INSTANCE=${INSTANCE}"
