#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MODULES_DIR="${SCRIPT_DIR}/modules"

if [[ "${EUID}" -ne 0 ]]; then
  echo "Erro: execute este script como root (ex.: sudo ./setup.sh)." >&2
  exit 1
fi

ask_yes_no() {
  local prompt="$1"
  local default="${2:-n}"
  local reply

  while true; do
    if [[ "$default" == "s" ]]; then
      read -r -p "$prompt [S/n]: " reply
      reply="${reply:-s}"
    else
      read -r -p "$prompt [s/N]: " reply
      reply="${reply:-n}"
    fi

    case "${reply,,}" in
      s|sim|y|yes) return 0 ;;
      n|nao|não|no) return 1 ;;
      *) echo "Resposta inválida. Digite 's' ou 'n'." ;;
    esac
  done
}

run_module() {
  local mod_file="$1"
  local mod_name="$2"

  if [[ ! -f "$mod_file" ]]; then
    echo "Aviso: módulo não encontrado em $mod_file" >&2
    return 1
  fi

  chmod +x "$mod_file"
  echo "=========================================="
  echo "Executando: $mod_name"
  echo "=========================================="
  "$mod_file"
}

echo "Proxmox Portable Lab - Instalador Modular"

# Módulo 1: Interface local / Modo Kiosk
if ask_yes_no "Configurar Módulo 1 (XFCE, LightDM e Modo Kiosk)?" "s"; then
  run_module "${MODULES_DIR}/01-display-kiosk.sh" "01-display-kiosk.sh"
fi

# Módulo 2: Periféricos e Bluetooth (opcional)
if ask_yes_no "Configurar Módulo 2 (Bluetooth e periféricos de E/S)?" "n"; then
  run_module "${MODULES_DIR}/02-io-peripherals.sh" "02-io-peripherals.sh"
fi

# Módulo 3: Energia e tampa do notebook (opcional)
if ask_yes_no "Configurar Módulo 3 (Energia, DPMS e tampa fechada)?" "n"; then
  run_module "${MODULES_DIR}/03-power-mgmt.sh" "03-power-mgmt.sh"
fi

# Módulo 4: Rede local, DHCP/DNS e operação híbrida (opcional)
if ask_yes_no "Configurar Módulo 4 (Rede híbrida e dnsmasq)?" "n"; then
  run_module "${MODULES_DIR}/04-network-dns.sh" "04-network-dns.sh"
fi

echo "Concluído."