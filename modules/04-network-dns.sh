#!/usr/bin/env bash
set -euo pipefail

if [[ "${EUID}" -ne 0 ]]; then
  echo "Erro: execute este módulo como root." >&2
  exit 1
fi

# Ajuste estes parâmetros conforme o seu cenário antes de executar em produção/laboratório
LAB_IFACE="${LAB_IFACE:-}"
LAB_SUBNET_PREFIX="${LAB_SUBNET_PREFIX:-192.168.50}"
DHCP_RANGE_START="${DHCP_RANGE_START:-${LAB_SUBNET_PREFIX}.100}"
DHCP_RANGE_END="${DHCP_RANGE_END:-${LAB_SUBNET_PREFIX}.150}"
LEASE_TIME="${LEASE_TIME:-12h}"
DNSMASQ_CONF="/etc/dnsmasq.d/99-portable-lab.conf"

echo "[1/3] Instalando dnsmasq..."
apt-get update
DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends dnsmasq

if [[ -z "$LAB_IFACE" ]]; then
  echo "Aviso: LAB_IFACE não foi definida."
  echo "Interfaces disponíveis:"
  ip -br link show
  echo "Defina LAB_IFACE (ex.: LAB_IFACE=vmbr0 ./modules/04-network-dns.sh) para ativar o DHCP/DNS na interface desejada."
  exit 0
fi

echo "[2/3] Gerando configuração em ${DNSMASQ_CONF} para a interface ${LAB_IFACE}..."
if [[ -f "$DNSMASQ_CONF" ]]; then
  cp "$DNSMASQ_CONF" "${DNSMASQ_CONF}.bak.$(date +%Y%m%d%H%M%S)"
fi

cat <<EOF > "$DNSMASQ_CONF"
# Configuração gerada pelo Proxmox Portable Lab (Módulo 04)
interface=${LAB_IFACE}
bind-interfaces
dhcp-range=${DHCP_RANGE_START},${DHCP_RANGE_END},${LEASE_TIME}
dhcp-option=option:router,${LAB_SUBNET_PREFIX}.1
dhcp-option=option:dns-server,${LAB_SUBNET_PREFIX}.1
domain-needed
bogus-priv
EOF

echo "[3/3] Validando e reiniciando o serviço dnsmasq..."
dnsmasq --test
systemctl enable --now dnsmasq

echo "Módulo 04 concluído na interface ${LAB_IFACE}."