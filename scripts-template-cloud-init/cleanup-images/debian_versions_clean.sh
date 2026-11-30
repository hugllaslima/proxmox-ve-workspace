#!/usr/bin/env bash
# ==============================================================================
# Script: debian_versions_clean.sh
# Descrição: Script de sanitização e preparação para sistemas baseados em Debian.
#            Instala qemu-guest-agent, limpa logs, cache e histórico.
# ==============================================================================

# Se for Debian 10 (Buster - EOL/Arquivado), ajusta os repositórios para archive.debian.org
if grep -qi 'buster' /etc/os-release 2>/dev/null; then
    echo "Debian 10 (Buster) detectado: ajustando repositórios para archive.debian.org..."
    sudo tee /etc/apt/sources.list > /dev/null << 'EOF'
deb http://archive.debian.org/debian/ buster main contrib non-free
deb http://archive.debian.org/debian-security buster/updates main contrib non-free
EOF
    echo 'Acquire::Check-Valid-Until "false";' | sudo tee /etc/apt/apt.conf.d/99archive > /dev/null
fi

# Se for Debian 11 (Bullseye - EOL/Arquivado), ajusta os repositórios para archive.debian.org
if grep -qi 'bullseye' /etc/os-release 2>/dev/null; then
    echo "Debian 11 (Bullseye) detectado: ajustando repositórios para archive.debian.org..."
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

# Instala o QEMU Guest Agent e habilita o serviço no systemd
sudo apt update && sudo apt install -y qemu-guest-agent
if systemctl list-unit-files | grep -q 'qemu-guest-agent'; then
    sudo systemctl enable --now qemu-guest-agent
fi

# Limpeza do cache do APT e remoção de pacotes órfãos
sudo apt clean && sudo apt autoremove -y

# Sanitização de logs do Cloud-Init e do sistema
sudo cloud-init clean --logs
sudo find /var/log -type f -exec truncate -s 0 {} \;

# Reset do machine-id para evitar conflitos de IP em clones
sudo truncate -s 0 /etc/machine-id
sudo rm -f /var/lib/dbus/machine-id
sudo ln -s /etc/machine-id /var/lib/dbus/machine-id

# Limpeza de históricos e arquivos temporários de todos os usuários (/home/*) e do root (/root)
sudo find /root /home -maxdepth 2 -type f \( -name ".*history*" -o -name ".lesshst" \) -exec truncate -s 0 {} + 2>/dev/null || true
sudo find /root /home -maxdepth 2 -type f \( -name ".*history*" -o -name ".lesshst" \) -exec rm -f {} + 2>/dev/null || true

# Finalização: Remove o próprio script e desliga a VM
[ -f "$0" ] && rm -f "$0"
unset HISTFILE
history -c 2>/dev/null || true
sudo poweroff
