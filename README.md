# Homelab

Todo el homelab como código: un servidor Ubuntu + Docker Compose, configurado con Ansible y respaldado con restic.
Si el servidor muere, la reinstalación es: Ubuntu Server limpio → `make bootstrap` → restaurar datos.

## Hardware objetivo

ASUS X555LA · i3-4030U · 6 GB RAM · 500 GB · Ubuntu Server (sin entorno gráfico)

## Estructura

```
homelab/
├── Makefile              # Atajos: make up, make backup, make ps ...
├── .env.example          # Variables globales (copiar a .env)
├── ansible/              # Configuración del SO (usuario, docker, tailscale, firewall)
├── stacks/               # Un docker-compose por servicio
│   ├── cloudflared/      # Túnel de Cloudflare (publica servicios)
│   ├── nextcloud/        # Nube personal (+ Postgres + Redis)
│   ├── vaultwarden/      # Gestor de contraseñas
│   ├── uptime-kuma/      # Monitoreo
│   ├── dozzle/           # Logs de contenedores
│   ├── adguard/          # DNS con bloqueo (solo para tus dispositivos)
│   └── backup/           # restic -> USB + Backblaze B2
├── scripts/              # bootstrap, up/down, backup, restore
└── docs/                 # Reinstalación, decisiones, runbook
```

## Principios

1. **Todo lo que cambia el sistema está en el repo.** Nada de "lo configuré a mano un día".
2. **Los secretos NO se suben.** Cada stack tiene `.env.example` (se sube) y `.env` (ignorado por Git).
   Guarda tus `.env` reales en Vaultwarden o en un archivo cifrado (ver `docs/secretos.md`).
3. **Datos fuera del repo.** Los volúmenes viven en `/srv/homelab/<servicio>` y se respaldan con restic.
4. **Cada decisión importante se anota** en `docs/decisiones.md`.

## Inicio rápido (servidor nuevo)

Ver [`docs/00-reinstalar.md`](docs/00-reinstalar.md). Resumen:

```bash
git clone <tu-repo> ~/homelab && cd ~/homelab
./scripts/bootstrap.sh        # instala ansible y aplica la configuración base
cp .env.example .env && nano .env
make env-init                 # crea .env de cada stack desde su .env.example
# edita los .env de cada stack (stacks/*/.env)
make up                       # levanta todos los stacks
```

## Comandos útiles

| Comando | Qué hace |
|---|---|
| `make up` | Levanta todos los stacks |
| `make down` | Detiene todos los stacks |
| `make ps` | Estado de todos los contenedores |
| `make update` | Descarga imágenes nuevas y recrea |
| `make up-STACK` | Levanta un stack, ej. `make up-nextcloud` |
| `make logs-STACK` | Logs de un stack |
| `make backup` | Ejecuta el respaldo ahora |
| `make ansible` | Reaplica la configuración del SO |
| `make lint` | Valida los compose |
