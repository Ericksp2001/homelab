# Decisiones de diseño

Formato: fecha · decisión · motivo. Añade una línea cada vez que cambies algo importante.

- **2026-11-07 · Ubuntu Server + Docker Compose (sin Proxmox/Kubernetes).**
  Hardware: i3-4030U (2 núcleos/4 hilos), 6 GB RAM. Las VMs y k8s consumirían demasiados recursos.
- **2026-11-07 · Un compose por servicio en `stacks/`.**
  Se puede levantar, actualizar y depurar cada servicio por separado.
- **2026-11-07 · Cloudflare Tunnel para exposición pública.**
  No hay acceso al router (red de la empresa), así que no se puede abrir puertos.
- **2026-11-07 · Tailscale para administración privada.**
  Paneles (Uptime Kuma, Dozzle, AdGuard) solo accesibles por la VPN, vía `BIND_IP`.
- **2026-11-07 · AdGuard solo para dispositivos propios.**
  No se controla el DHCP de la red; se usa como DNS en Tailscale.
- **2026-11-07 · Nextcloud en lugar de Immich.**
  Immich es pesado para 6 GB de RAM.
- **2026-11-07 · Datos en `/srv/homelab`, fuera del repo.**
  El repo solo tiene configuración; los datos se respaldan con restic (USB + B2).
- **2026-11-07 · Secretos en `.env` ignorados + `secrets.tar.gz.gpg` cifrado.**
  Simple y recuperable. Migrar a SOPS+age si crece.
- **2026-11-07 · Ansible ejecutado localmente en el servidor.**
  Evita depender de otro equipo; el inventario permite apuntar a un host remoto si hace falta.
