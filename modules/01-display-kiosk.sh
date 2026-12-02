#!/usr/bin/env bash
set -euo pipefail

if [[ "${EUID}" -ne 0 ]]; then
  echo "Erro: execute este módulo como root." >&2
  exit 1
fi

KIOSK_USER="${KIOSK_USER:-pve-kiosk}"
PVE_URL="${PVE_URL:-https://localhost:8006}"

echo "[1/4] Atualizando índices e instalando XFCE, LightDM e navegador..."
apt-get update
DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
  xfce4 \
  xfce4-terminal \
  lightdm \
  chromium \
  x11-xserver-utils

echo "[2/4] Garantindo usuário dedicado para a sessão local..."
if ! id "$KIOSK_USER" >/dev/null 2>&1; then
  useradd -m -s /bin/bash "$KIOSK_USER"
fi

echo "[3/4] Configurando autostart em modo kiosk para o usuário ${KIOSK_USER}..."
AUTOSTART_DIR="/home/${KIOSK_USER}/.config/autostart"
mkdir -p "$AUTOSTART_DIR"

cat <<EOF > "${AUTOSTART_DIR}/proxmox-kiosk.desktop"
[Desktop Entry]
Type=Application
Name=Proxmox Kiosk
Exec=sh -c 'xset s off; xset -dpms; xset s noblank; exec chromium --kiosk --ignore-certificate-errors "${PVE_URL}"'
X-GNOME-Autostart-enabled=true
EOF

chown -R "${KIOSK_USER}:${KIOSK_USER}" "/home/${KIOSK_USER}/.config"

echo "[4/4] Configurando LightDM para autologin em ${KIOSK_USER}..."
mkdir -p /etc/lightdm/lightdm.conf.d
cat <<EOF > /etc/lightdm/lightdm.conf.d/99-portable-lab-kiosk.conf
[Seat:*]
autologin-user=${KIOSK_USER}
autologin-user-timeout=0
user-session=xfce
EOF

systemctl enable lightdm

echo "Módulo 01 concluído. Reinicie o sistema para testar a sessão gráfica."