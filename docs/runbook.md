# Runbook: operación diaria

## Montar el disco USB de respaldos (una sola vez)

```bash
lsblk -f                                  # identifica el USB, ej. /dev/sdb1
sudo mkdir -p /mnt/backup
sudo blkid /dev/sdb1                      # copia el UUID
echo 'UUID=TU-UUID /mnt/backup ext4 defaults,nofail 0 2' | sudo tee -a /etc/fstab
sudo mount -a
```

`nofail` evita que el servidor se quede colgado en el arranque si el USB no está conectado.
Si el disco es NTFS/exFAT, cambia `ext4` por el tipo correspondiente (mejor formatearlo en ext4).

## Respaldos

- Automático: timer `homelab-backup.timer` (diario, 03:30). Ver: `systemctl list-timers | grep homelab`
- Manual: `make backup`
- Logs: `journalctl -u homelab-backup.service -e`
- ¿Falló el último? `systemctl status homelab-backup.service` (sale `failed` si cualquier destino,
  el dump o el USB fallaron; un snapshot incompleto por permisos también cuenta como fallo)
- Alerta: define `HEALTHCHECK_URL` en `stacks/backup/.env` con un monitor Push de Uptime Kuma
- Listar snapshots: `RESTIC_REPOSITORY=/mnt/backup/restic restic snapshots` (con `RESTIC_PASSWORD` exportado)
- **Prueba de restauración**: cada 3 meses, restaura a una carpeta temporal y abre un archivo:
  `restic restore latest --target /tmp/prueba --include /srv/homelab/vaultwarden`

Un respaldo que nunca se probó no es un respaldo.

## Actualizar servicios

```bash
make update          # pull + recrear
make ps
```

Antes de actualizar Nextcloud entre versiones mayores, haz `make backup`. Nextcloud no permite saltar
versiones mayores: actualiza de una en una.

## Añadir un servicio nuevo

1. `mkdir stacks/<nombre>` con `compose.yaml` y `.env.example`
2. Servicios públicos: red `proxy` + hostname en Cloudflare (y anótalo en `docs/cloudflare.md`)
3. Servicios privados: publica el puerto en `${BIND_IP:-127.0.0.1}:PUERTO:PUERTO`
4. Añade el nombre a `STACKS` y `UP_ORDER` en el `Makefile`
5. Si guarda datos: añade su carpeta a `homelab_data_subdirs` en `ansible/group_vars/all.yml`
6. Commit

## Problemas frecuentes

| Síntoma | Causa probable |
|---|---|
| Nextcloud: "Acceso desde un dominio no de confianza" | Revisa `NEXTCLOUD_DOMAIN` o `occ config:system:get trusted_domains` |
| Nextcloud: bucle de redirecciones HTTPS | Faltan `OVERWRITEPROTOCOL=https` / `TRUSTED_PROXIES` |
| Puerto publicado y accesible desde la LAN | Docker salta ufw; usa `BIND_IP` |
| AdGuard no inicia: puerto 53 ocupado | `BIND_IP` debe ser la IP de Tailscale, no `0.0.0.0` |
| Laptop se suspende | `sudo systemctl status sleep.target` debe estar `masked`; reinicia |
| Batería inflada o muy caliente | Quita la batería si el equipo va a estar siempre conectado |
