#!/usr/bin/env bash
# ==============================================================================
# Script: alpine_versions_clean.sh
# Descrição: Script de sanitização e preparação para Alpine Linux.
#            Instala qemu-guest-agent, limpa logs, cache e histórico.
# ==============================================================================

# No Alpine, o processo de instalação de pacotes é via apk e serviços via OpenRC
sudo apk add qemu-guest-agent
sudo rc-update add qemu-guest-agent default
sudo /etc/init.d/qemu-guest-agent start

# Limpeza de cache de pacotes (Alpine é mínimo, tem menos logs)
sudo apk cache clean
sudo rm -rf /var/cache/apk/*

# Truncar o machine-id (se existir) para gerar um novo no próximo boot
[ -f /etc/machine-id ] && sudo truncate -s 0 /etc/machine-id

# Limpeza de históricos e arquivos temporários de todos os usuários (/home/*) e do root (/root)
sudo find /root /home -maxdepth 2 -type f \( -name ".*history*" -o -name ".lesshst" \) -exec truncate -s 0 {} + 2>/dev/null || true
sudo find /root /home -maxdepth 2 -type f \( -name ".*history*" -o -name ".lesshst" \) -exec rm -f {} + 2>/dev/null || true

# Finalização: Remove o próprio script e desliga a VM
[ -f "$0" ] && rm -f "$0"
unset HISTFILE
history -c 2>/dev/null || true
sudo poweroff
