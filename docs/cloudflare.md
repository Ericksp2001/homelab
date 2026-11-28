# Cloudflare Tunnel

El túnel corre en el contenedor `cloudflared` (token en `stacks/cloudflared/.env`). Las rutas se
configuran en el panel, así que **documéntalas aquí** para poder recrearlas.

Panel: Cloudflare Zero Trust → Networks → Tunnels → tu túnel → Public Hostnames.

| Hostname | Servicio (URL interna) | Notas |
|---|---|---|
| `nube.example.com` | `http://nextcloud:80` | Límite de subida de 100 MB en plan gratis |
| `pass.example.com` | `http://vaultwarden:80` | Protegerlo con Cloudflare Access |

Los contenedores se alcanzan por nombre porque comparten la red Docker `proxy`.

## Protección con Cloudflare Access (recomendado)

Zero Trust → Access → Applications → Add → Self-hosted.
- Para Vaultwarden: política que permita solo tu correo. Excepción: la app móvil no pasa por el
  login web de Access; si la usas, deja Access solo en `/admin`.
- Nunca expongas por el túnel: Dozzle, Uptime Kuma, AdGuard ni Portainer. Esos van por Tailscale.

## Qué NO hacer

- No abras puertos en el router (de todas formas no tienes acceso).
- No uses el túnel para streaming de video (viola los términos del plan gratuito); usa Tailscale.
