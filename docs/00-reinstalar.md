# Reinstalar el servidor desde cero

Tiempo estimado: ~30 min + lo que tarde la restauración de datos.

## 1. Sistema operativo

1. Instala **Ubuntu Server 24.04 LTS** (sin entorno gráfico) en la laptop.
   - Usuario normal con sudo, hostname `server`, instala **OpenSSH server**.
   - Disco completo con LVM o particionado simple; no hace falta cifrado.
2. Conéctala por **cable** si puedes (más estable que Wi-Fi para un servidor).
3. Actualiza: `sudo apt update && sudo apt full-upgrade -y && sudo reboot`

## 2. Clonar el repo y configurar el SO

```bash
git clone <URL-de-tu-repo> ~/homelab
cd ~/homelab
./scripts/bootstrap.sh
```

Esto instala Docker, Tailscale, restic, ufw, ignora la tapa de la laptop, crea `/srv/homelab/*`,
la red Docker `proxy` y el timer de respaldos diarios.

Cierra sesión y vuelve a entrar (grupo `docker`) y luego:

```bash
sudo tailscale up
tailscale ip -4        # anota esta IP: es tu BIND_IP
```

## 3. Secretos

Opción A, si tienes `secrets.tar.gz.gpg` en el repo:

```bash
./scripts/secrets.sh decrypt      # pide la frase de contraseña
```

Opción B, instalación nueva:

```bash
make env-init
# edita .env y stacks/*/.env (ver docs/secretos.md)
```

En `uptime-kuma`, `dozzle` y `adguard` pon `BIND_IP=<tu IP de tailscale>`.

## 4. Restaurar datos (solo si es una reinstalación)

```bash
make env-init                # si no restauraste los .env
sudo mount /dev/sdX1 /mnt/backup    # si usas el USB (ver docs/runbook.md)
./scripts/restore.sh /mnt/backup/restic latest
# o desde B2:
./scripts/restore.sh b2:NOMBRE-BUCKET:homelab latest
```

Sigue las instrucciones que imprime el script para cargar el dump de Postgres.

## 5. Levantar servicios

```bash
make up
make ps
```

## 6. Cloudflare Tunnel

Si el token del túnel no cambió, `cloudflared` reconecta solo. Si creaste un túnel nuevo, actualiza
`TUNNEL_TOKEN` y revisa los hostnames en [`cloudflare.md`](cloudflare.md).

## 7. Verificación

- [ ] `https://<nube>` abre Nextcloud y puedes entrar
- [ ] `https://<pass>` abre Vaultwarden y tus claves están
- [ ] Uptime Kuma accesible por Tailscale: `http://<IP-tailscale>:3001`
- [ ] `sudo systemctl list-timers | grep homelab` muestra el respaldo
- [ ] Ejecuta `make backup` una vez y revisa que termina sin errores
