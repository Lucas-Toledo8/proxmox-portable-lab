# Proxmox Portable Lab

Proposta de arquitetura de laboratório de virtualização portátil e híbrido baseado no reúso de *notebooks* no ecossistema Linux (Debian, Proxmox VE, XFCE, *LightDM* e serviços nativos do sistema hospedeiro), organizada por meio de *scripts* modulares de automação.

> **Aviso importante:** Este projeto apresenta uma estrutura modular de apoio e configuração para ambientes de laboratório e testes. Como os *scripts* alteram parâmetros de sessão gráfica, periféricos, energia e rede no sistema hospedeiro, revise as variáveis antes de executar e faça testes em ambiente controlado antes de utilizar em cenários críticos.

---

## Estrutura do Repositório

```text
proxmox-portable-lab/
├── docs                     # Documentação acadêmica
├── README.md                # Documentação, requisitos e tutorial passo a passo
├── setup.sh                 # Script orquestrador interativo
└── modules/                 # Scripts modulares independentes
    ├── 01-display-kiosk.sh  # XFCE, LightDM e acesso local ao painel em modo kiosk
    ├── 02-io-peripherals.sh # Suporte a Bluetooth (bluez/blueman) e periféricos de E/S
    ├── 03-power-mgmt.sh     # Políticas de energia, suspensão e tampa fechada (systemd-logind)
    └── 04-network-dns.sh    # Rede híbrida, DHCP/DNS local e endereçamento (dnsmasq)
```

---

## Pré-requisitos

* *Notebook* com suporte a virtualização por *hardware* (*Intel VT-x* / *AMD-V*) habilitado na BIOS/UEFI e armazenamento compatível com o hipervisor.
* Sistema base Debian / Proxmox VE instalado e funcional no *notebook*.
* Acesso como `root` (ou via `sudo`) no terminal do hospedeiro.
* Finais de linha em formato `LF` nos arquivos `.sh` (padrão Linux).

---

## Passo a Passo de Instalação e Uso

### Passo 1: Clonar o repositório e acessar a pasta no VS Code ou terminal

```bash
git clone https://github.com/Lucas-Toledo8/proxmox-portable-lab.git
cd proxmox-portable-lab
```

Se estiver editando no VS Code, verifique na barra inferior direita que a codificação seja **UTF-8** e o final de linha seja **LF**.

### Passo 2: Conferir e ajustar variáveis importantes antes de executar

Antes de rodar o orquestrador ou cada módulo individualmente, confira os pontos de configuração principais:

1. **Nome da máquina (*hostname*) e login/senha do sistema ou do Proxmox VE**
   * **Nome da máquina (*hostname*):** caso precise alterar o nome do nó no sistema Linux antes ou depois da automação, você pode conferir e ajustar com:
     ```bash
     hostnamectl
     sudo hostnamectl set-hostname nome-do-seu-no
     ```
     *(Lembre-se também de conferir `/etc/hosts` para que o nome do nó resolva corretamente para o IP local do servidor).*
   * **Login e senha:** os *scripts* de automação não devem armazenar senhas fixas (*hardcoded*) dentro do código-fonte por questões de segurança.
     * Para o **acesso ao painel web do Proxmox VE**, o login e a senha são gerenciados diretamente na autenticação do Proxmox VE (ex.: usuário `root` ou usuários configurados no *realm* PAM/PVE).
     * Para o **usuário local da sessão gráfica *kiosk*** (ex.: `KIOSK_USER` no `01-display-kiosk.sh`), caso queira definir ou alterar a senha do usuário local criado no sistema após a instalação, use:
       ```bash
       sudo passwd pve-kiosk
       ```

2. **Variáveis do Módulo 1 (`modules/01-display-kiosk.sh`)**
   * `KIOSK_USER`: usuário local dedicado à sessão gráfica (padrão: `pve-kiosk`).
   * `PVE_URL`: endereço de acesso ao painel do Proxmox VE (padrão: `https://localhost:8006`). Se você acessa por IP ou nome específico, ajuste essa variável antes de executar.

3. **Variáveis do Módulo 2 (`modules/02-io-peripherals.sh`)**
   * `KIOSK_USER`: mesmo usuário da sessão gráfica, para inclusão no grupo `bluetooth` quando aplicável.

4. **Variáveis do Módulo 3 (`modules/03-power-mgmt.sh`)**
   * Políticas em `/etc/systemd/logind.conf`: `HandleLidSwitch`, `HandleLidSwitchExternalPower` e `HandleLidSwitchDocked` (padrão `ignore` para manter o *notebook* ativo com a tampa fechada). Antes de aplicar, o *script* cria um *backup* automático do arquivo original.

5. **Variáveis do Módulo 4 (`modules/04-network-dns.sh`)**
   * `LAB_IFACE`: interface de rede alvo (ex.: `vmbr0` ou outra interface configurada). Se não for informada, o *script* apenas lista as interfaces disponíveis e avisa antes de ativar o serviço.
   * `LAB_SUBNET_PREFIX`: prefixo da sub-rede local (padrão: `192.168.50`).
   * `DHCP_RANGE_START` e `DHCP_RANGE_END`: faixa de IPs distribuída via DHCP (padrão: `192.168.50.100` a `192.168.50.150`).
   * `LEASE_TIME`: tempo de concessão do IP (padrão: `12h`).
   * **Conferência de DNS:** após configurar o `dnsmasq` e a rede, você pode conferir a resolução de nomes e o servidor DNS ativo com comandos como:
     ```bash
     resolvectl status
     cat /etc/resolv.conf
     nslookup localhost
     ```

### Passo 3: Dar permissão de execução e rodar o instalador

Para executar o fluxo interativo completo pelo orquestrador:

```bash
chmod +x setup.sh modules/*.sh
sudo ./setup.sh
```

Se preferir rodar apenas um módulo específico de forma independente:

```bash
chmod +x modules/03-power-mgmt.sh
sudo ./modules/03-power-mgmt.sh
```

Para o Módulo 4, informando a interface e ajustando variáveis na execução:

```bash
sudo LAB_IFACE=vmbr0 LAB_SUBNET_PREFIX=192.168.50 ./modules/04-network-dns.sh
```

### Passo 4: Conferir serviços e validar após a execução

* **Interface gráfica / *kiosk*:** confira o *status* do *LightDM* (`systemctl status lightdm`) e reinicie o equipamento quando estiver pronto para testar a sessão local.
* **Bluetooth:** abra o gerenciador gráfico (`blueman-manager`) ou utilize `bluetoothctl` para parear periféricos.
* **Energia / tampa:** verifique `/etc/systemd/logind.conf` e monitore a temperatura e a ventilação do *notebook* ao operar com a tampa fechada.
* **Rede e DNS:** valide a configuração com `dnsmasq --test`, confira `systemctl status dnsmasq` e teste a conectividade/resolução de nomes antes de conectar a redes externas já existentes.