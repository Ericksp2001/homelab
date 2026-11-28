#!/usr/bin/env bash
# Prepara un Ubuntu Server limpio: instala Ansible y aplica la configuración base.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

if [ "$(id -u)" -eq 0 ]; then
  echo "Ejecuta esto como tu usuario normal (con sudo), no como root." >&2
  exit 1
fi

echo "==> Instalando Ansible y Git"
sudo apt-get update
sudo apt-get install -y ansible git

echo "==> Aplicando configuración base (usuario: $USER)"
cd "$REPO_DIR/ansible"
ansible-playbook site.yml --ask-become-pass

cat <<EOF

Listo. Pasos manuales que quedan:
  1. Cierra sesión y vuelve a entrar (para que el grupo 'docker' tome efecto).
  2. sudo tailscale up           (autoriza el equipo en tu cuenta de Tailscale)
  3. cd $REPO_DIR && make env-init && edita los stacks/*/.env
  4. make up
EOF
