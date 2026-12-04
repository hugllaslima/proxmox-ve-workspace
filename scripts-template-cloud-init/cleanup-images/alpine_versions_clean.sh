#!/usr/bin/env sh
# ==============================================================================
# Script: alpine_versions_clean.sh
# Descrição: Script de sanitização e preparação para Alpine Linux.
#            Instala qemu-guest-agent, sudo e openssh-server-pam, limpa logs,
#            cache e histórico.
# ==============================================================================

if [ "$(id -u)" -eq 0 ]; then
    RUN_ROOT=""
elif command -v sudo >/dev/null 2>&1; then
    RUN_ROOT="sudo"
elif command -v doas >/dev/null 2>&1; then
    RUN_ROOT="doas"
else
    echo "ERRO: execute este script como root (su - / doas sh) ou instale o sudo antes." >&2
    exit 1
fi

# Aguarda o Cloud-Init finalizar a configuração inicial de rede/DNS (limite de 20s para não travar em upgrades/metadata)
if command -v cloud-init >/dev/null 2>&1; then
    echo "Aguardando Cloud-Init (rede/DNS, até 20s)..."
    ci_done=0
    for _ in 1 2 3 4 5 6 7 8 9 10; do
        ci_status=$($RUN_ROOT cloud-init status 2>/dev/null || true)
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
    host="$1"
    for attempt in 1 2 3; do
        if command -v getent >/dev/null 2>&1 && getent hosts "$host" >/dev/null 2>&1; then
            return 0
        elif command -v nslookup >/dev/null 2>&1 && nslookup "$host" >/dev/null 2>&1; then
            return 0
        elif ping -c 1 -W 3 "$host" >/dev/null 2>&1; then
            return 0
        fi
        echo "Aviso: DNS ainda não resolveu '$host' (tentativa ${attempt}/3). Aguardando 3s..."
        sleep 3
    done
    return 1
}

is_qga_installed() {
    apk info -e qemu-guest-agent >/dev/null 2>&1 \
        && { [ -x /usr/sbin/qemu-ga ] || [ -x /sbin/qemu-ga ] || [ -x /usr/bin/qemu-ga ] || command -v qemu-ga >/dev/null 2>&1; }
}

# No Alpine, o processo de instalação de pacotes é via apk e serviços via OpenRC
if ! is_qga_installed || ! command -v sudo >/dev/null 2>&1 || ! apk info -e openssh-server-pam >/dev/null 2>&1; then
    if ! check_dns "dl-cdn.alpinelinux.org"; then
        echo "ERRO: falha na resolução de DNS para 'dl-cdn.alpinelinux.org'." >&2
        echo "A limpeza foi interrompida antes de apagar este script e desligar a VM." >&2
        echo "Verifique as configurações de DNS/rede e execute o script novamente." >&2
        exit 1
    fi
    $RUN_ROOT apk update && $RUN_ROOT apk add qemu-guest-agent sudo openssh-server-pam || true
fi

if ! is_qga_installed; then
    echo "ERRO: o pacote 'qemu-guest-agent' não foi instalado com sucesso." >&2
    echo "A limpeza foi interrompida antes de apagar este script e desligar a VM." >&2
    echo "Verifique o DNS/repositórios e execute o script novamente." >&2
    exit 1
fi

# Configura OpenSSH com PAM (permite chave SSH em clones mesmo sem senha) e desativa senha via SSH
if [ -f /etc/ssh/sshd_config ] && apk info -e openssh-server-pam >/dev/null 2>&1; then
    $RUN_ROOT sed -i 's/^#*UsePAM.*/UsePAM yes/' /etc/ssh/sshd_config
    grep -q '^UsePAM yes' /etc/ssh/sshd_config || echo 'UsePAM yes' | $RUN_ROOT tee -a /etc/ssh/sshd_config >/dev/null
    $RUN_ROOT sed -i 's/^#*PasswordAuthentication.*/PasswordAuthentication no/' /etc/ssh/sshd_config
    grep -q '^PasswordAuthentication no' /etc/ssh/sshd_config || echo 'PasswordAuthentication no' | $RUN_ROOT tee -a /etc/ssh/sshd_config >/dev/null
fi

$RUN_ROOT rc-update add qemu-guest-agent default
$RUN_ROOT /etc/init.d/qemu-guest-agent start || true

# Limpeza de cache de pacotes (Alpine é mínimo, tem menos logs)
$RUN_ROOT apk cache clean
$RUN_ROOT rm -rf /var/cache/apk/*
if command -v cloud-init >/dev/null 2>&1; then
    $RUN_ROOT cloud-init clean --logs || true
fi

# Truncar o machine-id (se existir) para gerar um novo no próximo boot
[ -f /etc/machine-id ] && $RUN_ROOT truncate -s 0 /etc/machine-id

# Limpeza de históricos e arquivos temporários de todos os usuários (/home/*) e do root (/root)
$RUN_ROOT find /root /home -maxdepth 2 -type f \( -name ".*history*" -o -name ".lesshst" \) -exec truncate -s 0 {} + 2>/dev/null || true
$RUN_ROOT find /root /home -maxdepth 2 -type f \( -name ".*history*" -o -name ".lesshst" \) -exec rm -f {} + 2>/dev/null || true

# Finalização: Remove o próprio script e desliga a VM
[ -f "$0" ] && rm -f "$0"
unset HISTFILE
history -c 2>/dev/null || true
sync
$RUN_ROOT poweroff
