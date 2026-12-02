#!/usr/bin/env bash
set -euo pipefail

if [[ "${EUID}" -ne 0 ]]; then
  echo "Erro: execute este módulo como root." >&2
  exit 1
fi

LOGIND_CONF="/etc/systemd/logind.conf"
BACKUP_CONF="/etc/systemd/logind.conf.bak.$(date +%Y%m%d%H%M%S)"

echo "[1/3] Criando cópia de segurança de ${LOGIND_CONF}..."
if [[ -f "$LOGIND_CONF" ]]; then
  cp "$LOGIND_CONF" "$BACKUP_CONF"
fi

echo "[2/3] Configurando políticas de tampa fechada no systemd-logind..."
apply_logind_setting() {
  local key="$1"
  local value="$2"

  if grep -qE "^#?${key}=" "$LOGIND_CONF"; then
    sed -i -E "s|^#?${key}=.*|${key}=${value}|" "$LOGIND_CONF"
  else
    printf "\n%s=%s\n" "$key" "$value" >> "$LOGIND_CONF"
  fi
}

# Mantém a execução contínua mesmo com a tampa fechada (na bateria ou na tomada)
apply_logind_setting "HandleLidSwitch" "ignore"
apply_logind_setting "HandleLidSwitchExternalPower" "ignore"
apply_logind_setting "HandleLidSwitchDocked" "ignore"

echo "[3/3] Aplicando configurações no systemd-logind..."
systemctl restart systemd-logind

echo "Módulo 03 concluído. Atenção à ventilação e ao consumo energético com a tampa fechada."