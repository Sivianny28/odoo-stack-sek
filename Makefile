    INSTANCE ?= cliente_ejemplo
    ENVFILE = instances/$(INSTANCE)/.env
    COMPOSE = docker compose --env-file $(ENVFILE) -f compose/odoo.yml -p odoo_$(INSTANCE)

    up:
		$(COMPOSE) up -d

    down:
		$(COMPOSE) down

    pull:
		$(COMPOSE) pull

    restart:
		$(COMPOSE) down && $(COMPOSE) up -d

    logs:
		$(COMPOSE) logs -f --tail=200

    ps:
		$(COMPOSE) ps
