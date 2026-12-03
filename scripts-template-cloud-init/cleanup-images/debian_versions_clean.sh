#!/usr/bin/env bash
# ==============================================================================
# Script: debian_versions_clean.sh
# Descrição: Script de sanitização e preparação para sistemas baseados em Debian.
#            Instala qemu-guest-agent, limpa logs, cache e histórico.
# ==============================================================================

# Aguarda o Cloud-Init finalizar a configuração inicial de rede/DNS (limite de 20s para não travar em upgrades/metadata)
if command -v cloud-init >/dev/null 2>&1; then
    echo "Aguardando Cloud-Init (rede/DNS, até 20s)..."
    ci_done=0
    for _ in 1 2 3 4 5 6 7 8 9 10; do
        ci_status=$(sudo cloud-init status 2>/dev/null || true)
        case "$ci_status" in
            *done*|*disabled*|*error*) ci_done=1; break ;;
        esac
        sleep 2
    done
    if [ "$ci_done" -eq 0 ]; then
        echo "Aviso: Cloud-Init ainda em execução em segundo plano (ex.: atualização de pacotes); prosseguindo..."
    fi
fi

DNS_CHECK_HOST="deb.debian.org"

# Se for Debian 10 (Buster - EOL/Arquivado), ajusta os repositórios para archive.debian.org
if grep -qi 'buster' /etc/os-release 2>/dev/null; then
    echo "Debian 10 (Buster) detectado: ajustando repositórios para archive.debian.org..."
    DNS_CHECK_HOST="archive.debian.org"
    sudo tee /etc/apt/sources.list > /dev/null << 'EOF'
deb http://archive.debian.org/debian/ buster main contrib non-free
deb http://archive.debian.org/debian-security buster/updates main contrib non-free
EOF
    echo 'Acquire::Check-Valid-Until "false";' | sudo tee /etc/apt/apt.conf.d/99archive > /dev/null
fi

# Se for Debian 11 (Bullseye - EOL/Arquivado), ajusta os repositórios para archive.debian.org
if grep -qi 'bullseye' /etc/os-release 2>/dev/null; then
    echo "Debian 11 (Bullseye) detectado: ajustando repositórios para archive.debian.org..."
    DNS_CHECK_HOST="archive.debian.org"
    sudo tee /etc/apt/sources.list > /dev/null << 'EOF'
deb http://archive.debian.org/debian bullseye main contrib non-free
deb http://archive.debian.org/debian-security bullseye-security main contrib non-free
deb http://archive.debian.org/debian bullseye-updates main contrib non-free
EOF
    echo 'Acquire::Check-Valid-Until "false";' | sudo tee /etc/apt/apt.conf.d/99archive > /dev/null
fi

# Corrige o travamento de 5 minutos do boot por eth0 inexistente no Debian 10/11
if [ -f /etc/network/interfaces ]; then
    sudo sed -i 's/^auto eth0/# auto eth0/' /etc/network/interfaces
    sudo sed -i 's/^iface eth0 inet dhcp/allow-hotplug eth0\nallow-hotplug ens18\niface ens18 inet dhcp/' /etc/network/interfaces 2>/dev/null || true
fi

check_dns() {
    local host="$1"
    for attempt in 1 2 3; do
        if getent hosts "$host" >/dev/null 2>&1; then
            return 0
        fi
        echo "Aviso: DNS ainda não resolveu '$host' (tentativa ${attempt}/3). Aguardando 3s..."
        sleep 3
    done
    return 1
}

is_qga_installed() {
    dpkg-query -W -f='${Status}' qemu-guest-agent 2>/dev/null | grep -q "install ok installed" \
        && { [ -x /usr/sbin/qemu-ga ] || [ -x /sbin/qemu-ga ] || [ -x /usr/bin/qemu-ga ] || command -v qemu-ga >/dev/null 2>&1; }
}

# Instala o QEMU Guest Agent (com validação de DNS) e habilita o serviço no systemd
if ! is_qga_installed; then
    if ! check_dns "$DNS_CHECK_HOST"; then
        echo "ERRO: falha na resolução de DNS para '$DNS_CHECK_HOST'." >&2
        echo "A limpeza foi interrompida antes de apagar este script e desligar a VM." >&2
        echo "Verifique as configurações de DNS/rede e execute o script novamente." >&2
        exit 1
    fi
    sudo apt update && sudo apt install -y qemu-guest-agent || true
fi

if ! is_qga_installed; then
    echo "ERRO: o pacote 'qemu-guest-agent' não foi instalado com sucesso." >&2
    echo "A limpeza foi interrompida antes de apagar este script e desligar a VM." >&2
    echo "Verifique o DNS/repositórios e execute o script novamente." >&2
    exit 1
fi

if systemctl list-unit-files | grep -q 'qemu-guest-agent'; then
    sudo systemctl enable --now qemu-guest-agent || true
fi

# Limpeza do cache do APT e remoção de pacotes órfãos
sudo apt clean && sudo apt autoremove -y

# Sanitização de logs do Cloud-Init e do sistema
sudo cloud-init clean --logs
sudo find /var/log -type f -exec truncate -s 0 {} \;

# Reset do machine-id para evitar conflitos de IP em clones
sudo truncate -s 0 /etc/machine-id
if [ -d /var/lib/dbus ]; then
    sudo rm -f /var/lib/dbus/machine-id
    sudo ln -sf /etc/machine-id /var/lib/dbus/machine-id
fi

# Limpeza de históricos e arquivos temporários de todos os usuários (/home/*) e do root (/root)
sudo find /root /home -maxdepth 2 -type f \( -name ".*history*" -o -name ".lesshst" \) -exec truncate -s 0 {} + 2>/dev/null || true
sudo find /root /home -maxdepth 2 -type f \( -name ".*history*" -o -name ".lesshst" \) -exec rm -f {} + 2>/dev/null || true

# Finalização: Remove o próprio script e desliga a VM
[ -f "$0" ] && rm -f "$0"
unset HISTFILE
history -c 2>/dev/null || true
sync
sudo poweroff
