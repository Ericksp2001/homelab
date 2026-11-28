# Manejo de secretos

Los `.env` reales **no se suben a Git** (están en `.gitignore`). Solo se suben los `.env.example`.

## Cómo no perderlos

`./scripts/secrets.sh encrypt` junta todos los `.env` en `secrets.tar.gz.gpg`, cifrado con una
frase de contraseña. Ese archivo sí se puede subir al repo (si el repo es privado, mejor).

```bash
./scripts/secrets.sh encrypt && git add secrets.tar.gz.gpg && git commit -m "Actualiza secretos"
```

Hazlo cada vez que cambies un `.env`.

## Dónde guardar las contraseñas importantes

Estas tres cosas deben estar **fuera del homelab** (si el servidor muere y están dentro, no hay recuperación):

1. La frase de contraseña de `secrets.sh`
2. `RESTIC_PASSWORD`
3. Acceso a tu cuenta de Cloudflare, Tailscale y Backblaze

Úsalo un gestor en la nube (p. ej. un Bitwarden cuenta aparte) o papel guardado en un lugar seguro.
**No uses tu propio Vaultwarden para esto.**

## Siguiente nivel (opcional)

Cuando te sientas cómodo, migra a [SOPS](https://github.com/getsops/sops) + [age](https://github.com/FiloSottile/age)
para cifrar cada `.env` individualmente y ver diffs en Git.
