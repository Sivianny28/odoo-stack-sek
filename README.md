# Odoo Stacks (Docker + GitHub)

Plantilla para gestionar **muchas instancias de Odoo en un mismo servidor Linux** usando Docker Compose,
con los **addons organizados** y cada instancia parametrizada por su propio archivo `.env`.

> **Idea clave**: un *monorepo* con **una sola plantilla de Compose** (`compose/odoo.yml`), y **una carpeta por instancia**
en `instances/`. Cada instancia aporta su `.env` y sus addons específicos; los addons **compartidos** y de **terceros**
se colocan en `addons/`.

---

## Estructura

```text
odoo-stacks/
├─ compose/
│  └─ odoo.yml                  # Plantilla Compose reutilizable para todas las instancias
├─ addons/
│  ├─ common/                   # Addons propios compartidos (este repo)
│  └─ thirdparty/               # Addons de terceros (submódulos o subtree)
├─ instances/                   # Una carpeta por instancia
│  └─ cliente_ejemplo/
│     ├─ addons/                # Addons específicos de esa instancia
│     └─ README.md
├─ scripts/
│  ├─ new-instance.sh           # Crea carpetas + .env de una nueva instancia
│  ├─ backup.sh                 # Respaldo DB + filestore
│  └─ restore.sh                # Restauración DB + filestore
├─ templates/
│  └─ .env.template             # Base para generar el .env de cada instancia
├─ backups/                     # Carpeta donde se guardan backups (no se sube a Git)
├─ Makefile                     # Atajos: up/down/logs para una instancia
└─ .gitignore
```

> **Nota**: Los archivos `.env` **no** deben subirse a Git. Usa `templates/.env.template` como base.

---

## Requisitos

- Docker y Docker Compose Plugin (v2).
- (Opcional) **Traefik** como reverse proxy en una red externa `proxy` con Let's Encrypt:
  ```bash
  docker network create proxy
  ```
  Si no vas a usar reverse proxy, comenta las `labels` en `compose/odoo.yml` y **expón un puerto** con `PUBLISHED_PORT`.

---

## Flujo de trabajo

### 1) Crear una nueva instancia

```bash
# ejemplo: crea la instancia "cliente1"
scripts/new-instance.sh cliente1
# edita el FQDN si aplica (odoo-cliente1.midominio.com)

# levanta la instancia
make up INSTANCE=cliente1
```

El script:
- Crea `instances/cliente1/` y `instances/cliente1/addons/`.
- Genera `instances/cliente1/.env` a partir de `templates/.env.template` con contraseñas aleatorias.
- Ajusta variables clave: `INSTANCE`, `DB_NAME`, `DBFILTER`, `FQDN`, `ODOO_VERSION` (puedes pasarla como 2º parámetro).

### 2) Operar

```bash
make up INSTANCE=cliente1        # arrancar
make logs INSTANCE=cliente1      # ver logs
make restart INSTANCE=cliente1   # reiniciar
make down INSTANCE=cliente1      # detener
make ps INSTANCE=cliente1        # estado
```

### 3) Addons

- **Compartidos**: `addons/common/` (este repo).
- **De terceros**: `addons/thirdparty/` como **submódulos Git** (recomendado) o **git subtree**.
  - Submódulos:
    ```bash
    git submodule add https://github.com/OCA/server-tools addons/thirdparty/OCA/server-tools
    git submodule update --init --recursive
    # para actualizar a la rama remota
    git submodule update --remote --merge
    ```
  - Subtree (para traer solo partes de un repo grande):
    ```bash
    git subtree add --prefix addons/thirdparty/sale-reports https://github.com/ORG/repo.git main --squash
    git subtree pull --prefix addons/thirdparty/sale-reports https://github.com/ORG/repo.git main --squash
    ```
- **Específicos por instancia**: `instances/<instancia>/addons/`.

> Si un addon requiere `pip`, crea una imagen derivada de `odoo:<version>` con un `Dockerfile` y `requirements.txt`.

### 4) Actualizar Odoo (misma major)

1. Cambia `ODOO_VERSION` en `instances/<instancia>/.env` (por ej., `17.0` → último tag compatible).
2. Ejecuta:
   ```bash
   make pull INSTANCE=<instancia> && make restart INSTANCE=<instancia>
   ```

### 5) Backups y restauración

- **Backup**:
  ```bash
  scripts/backup.sh <instancia>
  ```
  Guarda `*.dump` (PostgreSQL) y `filestore_*.tar.gz` en `backups/<instancia>/`.

- **Restore** (detiene Odoo, restaura DB y filestore, y vuelve a arrancar):
  ```bash
  scripts/restore.sh <instancia> <ruta_al_dump> <ruta_al_filestore_tar.gz>
  ```

> Programa `scripts/backup.sh` en `cron` y sube a almacenamiento externo (S3/Backblaze) con `rclone` o usa `restic`.

---

## Seguridad y buenas prácticas

- **Nunca** subas `.env` a Git. Mantén `templates/.env.template` como referencia.
- Usa `DBFILTER` restrictivo (p. ej. `^odoo_cliente1$`) para evitar accesos cruzados.
- Un Postgres **por instancia** simplifica aislamiento y restores. Si compartes Postgres, extrema cuidados de credenciales.
- Considera CI (GitHub Actions) para `docker compose config` + linters (`pylint-odoo`).

---

## Solución de problemas rápida

- **Traefik / DNS**: verifica que `FQDN` resuelve a tu servidor y que la red `proxy` existe.
- **Permisos en volúmenes**: si ves errores de escritura, revisa `uid/gid` del contenedor y del host.
- **Límites de recursos**: ajusta `WORKERS` en `.env`. Más CPU/RAM → mejor para producción.

---

### Licencia
Este esqueleto se publica “tal cual”, sin garantías; úsalo bajo tu propio criterio.
