#!/usr/bin/env bash
set -euo pipefail

if [[ "${EUID}" -ne 0 ]]; then
  echo "Erro: execute este módulo como root." >&2
  exit 1
fi

echo "[1/3] Atualizando índices e instalando pilha Bluetooth e utilitários de E/S..."
apt-get update
DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
  bluez \
  blueman \
  usbutils \
  pciutils

echo "[2/3] Habilitando e iniciando o serviço Bluetooth..."
systemctl enable --now bluetooth

echo "[3/3] Adicionando usuário local ao grupo bluetooth (se existir)..."
KIOSK_USER="${KIOSK_USER:-pve-kiosk}"
if id "$KIOSK_USER" >/dev/null 2>&1; then
  usermod -aG bluetooth "$KIOSK_USER" || true
fi

echo "Módulo 02 concluído. Use 'blueman-manager' ou 'bluetoothctl' para parear dispositivos."