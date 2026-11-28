SHELL := /bin/bash
STACKS := cloudflared vaultwarden nextcloud uptime-kuma dozzle adguard
# Orden de arranque: cloudflared al final para no exponer nada a medio levantar
UP_ORDER := vaultwarden nextcloud uptime-kuma dozzle adguard cloudflared

.PHONY: help up down ps update env-init ansible backup lint

help:
	@grep -E '^[a-zA-Z_-]+:.*?## ' $(MAKEFILE_LIST) | awk 'BEGIN{FS=":.*?## "}{printf "  %-14s %s\n",$$1,$$2}'

env-init: ## Crea stacks/*/.env a partir de .env.example (si no existen)
	@for s in $(STACKS) backup; do \
	  if [ -f stacks/$$s/.env.example ] && [ ! -f stacks/$$s/.env ]; then \
	    cp stacks/$$s/.env.example stacks/$$s/.env && echo "creado stacks/$$s/.env"; \
	  fi; \
	done
	@[ -f .env ] || cp .env.example .env

up: ## Levanta todos los stacks
	@for s in $(UP_ORDER); do echo "==> $$s"; docker compose -f stacks/$$s/compose.yaml --env-file stacks/$$s/.env up -d || exit 1; done

down: ## Detiene todos los stacks
	@for s in $(STACKS); do docker compose -f stacks/$$s/compose.yaml --env-file stacks/$$s/.env down; done

ps: ## Estado de los contenedores
	@docker ps --format 'table {{.Names}}\t{{.Status}}\t{{.Image}}'

update: ## Actualiza imágenes y recrea contenedores
	@for s in $(UP_ORDER); do echo "==> $$s"; docker compose -f stacks/$$s/compose.yaml --env-file stacks/$$s/.env pull && docker compose -f stacks/$$s/compose.yaml --env-file stacks/$$s/.env up -d; done
	@docker image prune -f

up-%: ## Levanta un stack (make up-nextcloud)
	docker compose -f stacks/$*/compose.yaml --env-file stacks/$*/.env up -d

down-%: ## Detiene un stack
	docker compose -f stacks/$*/compose.yaml --env-file stacks/$*/.env down

logs-%: ## Logs de un stack
	docker compose -f stacks/$*/compose.yaml --env-file stacks/$*/.env logs -f --tail=100

ansible: ## Reaplica la configuración del SO
	cd ansible && ansible-playbook site.yml --ask-become-pass

backup: ## Ejecuta el respaldo ahora
	./scripts/backup.sh

lint: ## Valida la sintaxis de los compose
	@for s in $(STACKS); do \
	  echo "==> $$s"; \
	  docker compose -f stacks/$$s/compose.yaml --env-file stacks/$$s/.env.example config -q || exit 1; \
	done
