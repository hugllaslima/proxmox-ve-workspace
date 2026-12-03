#!/usr/bin/env bash
# ==============================================================================
# Script: ubuntu_versions_clean.sh
# Descrição: Script de sanitização e preparação para sistemas baseados em Ubuntu.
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
    if ! check_dns "archive.ubuntu.com"; then
        echo "ERRO: falha na resolução de DNS para 'archive.ubuntu.com'." >&2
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

sudo systemctl enable --now qemu-guest-agent || true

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
