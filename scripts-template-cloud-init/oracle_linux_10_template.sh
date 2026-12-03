#!/bin/bash
set -Eeuo pipefail

# ==============================================================================
# SCRIPT PARA CRIAÇÃO DE TEMPLATE CLOUD-INIT ORACLE LINUX 10 NO PROXMOX VE
# ==============================================================================
#
# Script: oracle_linux_10_template.sh
#
# Descrição:
#   Este script automatiza a criação de um template de máquina virtual (VM)
#   Oracle Linux 10 utilizando Cloud-Init no Proxmox VE (versões 7.x.x, 8.x.x e 9.x.x).
#
# Funcionalidades:
#   - Coleta e validação de dados em tempo real (ID, Nome, Storage, Tamanho do disco).
#   - Download e verificação da imagem Oracle Linux 10 Cloud-Init.
#   - Criação da estrutura base da VM (2 CPU, 2GB RAM).
#   - Importação e detecção dinâmica do disco no storage selecionado.
#   - Configuração de Hardware e Cloud-Init (virtio, boot, serial).
#   - Redimensionamento do disco.
#   - Revisão das configurações e conversão para Template.
#
# Autor:
#   Hugllas R. S. Lima
#
# Contato:
#   - https://www.linkedin.com/in/hugllas-r-s-lima/
#   - https://github.com/hugllaslima/proxmox-ve-workspace/tree/main/scripts-template-cloud-init
#
# Versão:
#   1.1
#
# Data:
#   09/04/2026
#
# Pré-requisitos:
#   - Acesso root no nó Proxmox VE (7.x.x, 8.x.x ou 9.x.x).
#   - Conexão com a internet para baixar a imagem cloud-init do Oracle Linux.
#   - Espaço suficiente no storage de destino para o disco da VM.
#
# Como usar:
#   1. chmod +x oracle_linux_10_template.sh
#   2. ./oracle_linux_10_template.sh
#   3. Siga as instruções interativas para configurar o template.
#
# Onde Utilizar:
#   - Diretamente no nó Proxmox VE (Shell).
#
# Notas Importantes:
#   - A imagem baixada ('OL10U1_x86_64-kvm-b291.qcow2') será armazenada em
#     '/var/lib/vz/template/iso'.
#   - A VM resultante será convertida em template e não poderá ser iniciada
#     diretamente.
#
# ------------------------------------------------------------------------------

# ==============================================================================
# INICIO DO SCRIPT
# ==============================================================================

# Cores para facilitar a leitura
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

VM_ID=''
VM_CREATED=0
trap 'status=$?; printf "${RED}Erro: comando falhou na linha %s (código %s): %s${NC}\n" "$LINENO" "$status" "$BASH_COMMAND" >&2; if [[ "$VM_CREATED" -eq 1 ]]; then printf "${RED}A VM %s pode ter sido criada parcialmente; verifique-a no Proxmox antes de executar novamente.${NC}\n" "$VM_ID" >&2; fi; exit "$status"' ERR

if [[ "$EUID" -ne 0 ]]; then
    echo -e "${RED}Erro: execute este script como root no nó Proxmox VE.${NC}" >&2
    exit 1
fi

for command_name in qm pvesm pvesh wget awk grep perl sed; do
    if ! command -v "$command_name" >/dev/null 2>&1; then
        echo -e "${RED}Erro: comando obrigatório não encontrado: $command_name${NC}" >&2
        exit 1
    fi
done

echo -e "${GREEN}=== Proxmox Cloud-Init Template Creator (Oracle Linux 10) ===${NC}"

# Verificação obrigatória de suporte x86-64-v3 na CPU do host Proxmox
CPU_MODEL=$(awk -F: '/^model name/ {gsub(/^[ \t]+/, "", $2); print $2; exit}' /proc/cpuinfo 2>/dev/null || echo "Desconhecido")
CPU_FLAGS=$(awk -F: '/^flags/ {print " " $2 " "; exit}' /proc/cpuinfo 2>/dev/null || true)
CPU_SUPPORTS_V3=1
for req_flag in avx avx2 bmi1 bmi2 fma f16c movbe xsave; do
    if [[ "$CPU_FLAGS" != *" $req_flag "* ]]; then
        CPU_SUPPORTS_V3=0
        break
    fi
done
if [[ "$CPU_FLAGS" != *" abm "* && "$CPU_FLAGS" != *" lzcnt "* ]]; then
    CPU_SUPPORTS_V3=0
fi

echo -e "CPU do nó Proxmox detectada: ${GREEN}${CPU_MODEL}${NC}"
if (( CPU_SUPPORTS_V3 == 1 )); then
    echo -e "CPU moderna compatível com ${GREEN}x86-64-v3${NC}. Prosseguindo automaticamente com a imagem padrão..."
    DISTRO_LABEL="Oracle Linux 10 (Update 1 - x86_64 v3)"
    DEFAULT_VM_NAME="oracle-linux-10-template"
    IMAGE_NAME="OL10U1_x86_64-kvm-b291.qcow2"
    IMAGE_URL="https://yum.oracle.com/templates/OracleLinux/OL10/u1/x86_64/$IMAGE_NAME"
else
    echo -e "${YELLOW}Aviso: Esta CPU (${CPU_MODEL}) é de geração anterior e NÃO suporta x86-64-v3 (AVX2/BMI/FMA).${NC}"
    echo -e "${YELLOW}O Oracle Linux 10 não possui build x86_64_v2 e entrará em loop de boot neste servidor.${NC}"
    echo -e "\nOpções disponíveis:"
    echo -e "  1) ${GREEN}Oracle Linux 9 (Update 8)${NC}  - Versão compatível com esta CPU x86-64-v2 (suporte até 2032) (Recomendado)"
    echo -e "  2) ${GREEN}Oracle Linux 8 (Update 10)${NC} - Versão 8 compatível com esta CPU (suporte até 2029)"
    echo -e "  3) ${YELLOW}Oracle Linux 10 (x86_64 v3)${NC} - Apenas se for exportar/migrar para outro nó com CPU moderna"
    echo -e "  4) ${RED}Cancelar e sair${NC} (Dica: use ./alma_linux_10_template.sh caso precise da série 10 nesta CPU)"

    while true; do
        read -r -p "Escolha uma opção [1, 2, 3 ou 4] (Tecle 'Enter' para \"1\"): " ARCH_CHOICE
        ARCH_CHOICE="${ARCH_CHOICE:-1}"
        case "$ARCH_CHOICE" in
            1)
                DISTRO_LABEL="Oracle Linux 9 (Update 8)"
                DEFAULT_VM_NAME="oracle-linux-9-template"
                IMAGE_NAME="OL9U8_x86_64-kvm-b293.qcow2"
                IMAGE_URL="https://yum.oracle.com/templates/OracleLinux/OL9/u8/x86_64/$IMAGE_NAME"
                break
                ;;
            2)
                DISTRO_LABEL="Oracle Linux 8 (Update 10)"
                DEFAULT_VM_NAME="oracle-linux-8-template"
                IMAGE_NAME="OL8U10_x86_64-kvm-b287.qcow2"
                IMAGE_URL="https://yum.oracle.com/templates/OracleLinux/OL8/u10/x86_64/$IMAGE_NAME"
                break
                ;;
            3)
                DISTRO_LABEL="Oracle Linux 10 (Update 1 - x86_64 v3)"
                DEFAULT_VM_NAME="oracle-linux-10-template"
                IMAGE_NAME="OL10U1_x86_64-kvm-b291.qcow2"
                IMAGE_URL="https://yum.oracle.com/templates/OracleLinux/OL10/u1/x86_64/$IMAGE_NAME"
                break
                ;;
            4)
                echo -e "${RED}Operação cancelada pelo usuário.${NC}"
                exit 0
                ;;
            *)
                echo -e "${RED}Erro: escolha somente 1, 2, 3 ou 4.${NC}"
                ;;
        esac
    done
fi

# 1. Pergunta o ID da VM
while true; do
    read -r -p "Digite o ID para a nova VM Template (ex: 9005): " VM_ID
    if [[ ! "$VM_ID" =~ ^[0-9]{1,9}$ ]]; then
        echo -e "${RED}Erro: informe um ID numérico entre 100 e 999999999.${NC}"
        continue
    fi

    VM_ID=$((10#$VM_ID))
    if (( VM_ID < 100 || VM_ID > 999999999 )); then
        echo -e "${RED}Erro: informe um ID numérico entre 100 e 999999999.${NC}"
        continue
    fi

    CLUSTER_RESOURCES=$(pvesh get /cluster/resources --type vm --output-format json)
    if grep -Eq "\"vmid\"[[:space:]]*:[[:space:]]*${VM_ID}([,}])" <<< "$CLUSTER_RESOURCES"; then
        echo -e "${RED}Erro: O ID $VM_ID já está em uso no cluster! Por favor, escolha outro ID.${NC}"
        continue
    fi
    break
done

# 2. Pergunta o Nome da VM
while true; do
    read -r -p "Digite o Nome para o Template (Tecle 'Enter' para \"${DEFAULT_VM_NAME}\"): " VM_NAME
    VM_NAME="${VM_NAME:-$DEFAULT_VM_NAME}"
    if [[ ! "$VM_NAME" =~ ^[A-Za-z0-9][A-Za-z0-9._-]{0,62}$ ]]; then
        echo -e "${RED}Erro: informe um nome de 1 a 63 caracteres, começando por letra ou número e usando apenas letras, números, ponto, hífen ou sublinhado.${NC}"
        continue
    fi
    break
done

# 3. Lista Storages disponíveis e pergunta onde alocar
echo -e "\nStorages disponíveis:"
STORAGE_STATUS=$(pvesm status)
awk 'NR>1 {printf "- %s (%s)\n", $1, $3}' <<< "$STORAGE_STATUS"
while true; do
    read -r -p "Em qual storage o disco será alocado? (ex: local-lvm): " STORAGE
    if ! awk -v storage="$STORAGE" 'NR>1 && $1 == storage && $3 == "active" {found=1} END {exit !found}' <<< "$STORAGE_STATUS"; then
        echo -e "${RED}Erro: storage '$STORAGE' inexistente ou inativo. Escolha um storage ativo da lista.${NC}"
        continue
    fi

    STORAGE_CONFIG=$(pvesh get "/storage/$STORAGE" --output-format json)
    STORAGE_CONTENT=$(perl -MJSON::PP -e 'local $/; $config = decode_json(<>); print $config->{content} // "";' <<< "$STORAGE_CONFIG")
    if [[ ! ",$STORAGE_CONTENT," =~ ,images, ]]; then
        echo -e "${RED}Erro: o storage '$STORAGE' não está configurado para armazenar discos de VM (conteúdo images). Escolha outro storage.${NC}"
        continue
    fi
    break
done

# 4. Pergunta o tamanho do disco (imagem base Oracle Linux possui 37 GB)
while true; do
    read -r -p "Qual o tamanho final do disco em GB? (Mínimo: 37, ex: 40): " DISK_SIZE
    if [[ ! "$DISK_SIZE" =~ ^[1-9][0-9]*$ ]]; then
        echo -e "${RED}Erro: informe um tamanho inteiro maior que zero, em GB.${NC}"
        continue
    fi
    if (( DISK_SIZE < 37 )); then
        echo -e "${YELLOW}Nota: A imagem base do Oracle Linux possui 37 GB. O Proxmox não permite encolher discos, portanto o tamanho de 37 GB será mantido.${NC}"
    fi
    break
done

# 5. Resumo e Confirmação de Início
echo -e "\n${GREEN}=== Resumo das Configurações do Template ===${NC}"
echo -e "ID da VM:           ${GREEN}$VM_ID${NC}"
echo -e "Nome do Template:   ${GREEN}$VM_NAME${NC}"
echo -e "Imagem Selecionada: ${GREEN}$DISTRO_LABEL ($IMAGE_NAME)${NC}"
echo -e "Storage Alvo:       ${GREEN}$STORAGE${NC}"
echo -e "Tamanho do Disco:   ${GREEN}${DISK_SIZE} GB${NC}"
echo -e "============================================"
while true; do
    read -r -p "As configurações acima estão corretas? Deseja iniciar a criação? (s/n): " START_CONFIRM
    if [[ "$START_CONFIRM" =~ ^[sSnN]$ ]]; then
        break
    fi
    echo -e "${RED}Erro: responda somente 's' para sim ou 'n' para cancelar.${NC}"
done

if [[ "$START_CONFIRM" =~ ^[nN]$ ]]; then
    echo -e "\n${RED}Operação cancelada pelo usuário. Nenhuma alteração foi realizada.${NC}"
    exit 0
fi

# --- Início do Processo ---


IMAGE_DIR="/var/lib/vz/template/iso"

echo -e "\n${GREEN}[1/6] Baixando/Verificando imagem ${DISTRO_LABEL}...${NC}"
mkdir -p "$IMAGE_DIR"
if [ ! -s "$IMAGE_DIR/$IMAGE_NAME" ]; then
    rm -f "$IMAGE_DIR/$IMAGE_NAME"
    wget -O "$IMAGE_DIR/$IMAGE_NAME" "$IMAGE_URL" || { rm -f "$IMAGE_DIR/$IMAGE_NAME"; echo -e "${RED}Erro ao baixar imagem!${NC}"; exit 1; }
else
    echo "Imagem já existe no diretório."
fi

echo -e "${GREEN}[2/6] Criando a estrutura da VM (2 CPU, 2GB RAM, CPU Host)...${NC}"
qm create "$VM_ID" --name "$VM_NAME" --memory 2048 --cores 2 --cpu host --net0 virtio,bridge=vmbr0 --ostype l26 --agent 1
VM_CREATED=1

echo -e "${GREEN}[3/6] Importando disco (isso pode demorar um pouco)...${NC}"
# Captura a saída para extrair o nome do arquivo criado se necessário
IMPORT_LOG=$(qm importdisk "$VM_ID" "$IMAGE_DIR/$IMAGE_NAME" "$STORAGE")
echo "$IMPORT_LOG"

# Identifica o caminho exato do volume importado (unused) diretamente da VM (compatível com Directory, LVM, ZFS, Ceph, etc.)
DISK_PATH=$(qm config "$VM_ID" | sed -nE 's/^unused[0-9]+:[[:space:]]*([^,[:space:]]+).*/\1/p' | head -n 1)

# Fallback 1: se não encontrar no qm config, extrai da mensagem do qm importdisk
if [[ -z "$DISK_PATH" ]]; then
    DISK_PATH=$(echo "$IMPORT_LOG" | sed -nE "s/.*'([^']+)'.*/\1/p" | sed -E 's/^unused[0-9]+://' | head -n 1)
fi

# Fallback 2: detecção baseada no tipo de storage
if [[ -z "$DISK_PATH" ]]; then
    STORAGE_TYPE=$(perl -MJSON::PP -e 'local $/; $config = decode_json(<>); print $config->{type} // "";' <<< "$STORAGE_CONFIG" 2>/dev/null || true)
    case "$STORAGE_TYPE" in
        dir|nfs|cifs|glusterfs|btrfs)
            DISK_PATH="$STORAGE:$VM_ID/vm-$VM_ID-disk-0.raw"
            ;;
        *)
            DISK_PATH="$STORAGE:vm-$VM_ID-disk-0"
            ;;
    esac
fi

if [[ -z "$DISK_PATH" ]]; then
    echo -e "${RED}Erro: não foi possível identificar o disco importado para a VM $VM_ID.${NC}" >&2
    exit 1
fi

echo -e "${GREEN}[4/6] Configurando Hardware e Cloud-Init...${NC}"
qm set "$VM_ID" --virtio0 "$DISK_PATH" >/dev/null
qm set "$VM_ID" --ide2 "$STORAGE:cloudinit" >/dev/null
qm set "$VM_ID" --boot order=virtio0 >/dev/null
qm set "$VM_ID" --serial0 socket --vga serial0 >/dev/null

get_virtio0_size_gb() {
    local disk_conf
    disk_conf=$(qm config "$VM_ID" | grep -E '^virtio0:' || true)
    perl -e '
        my $line = shift // "";
        if ($line =~ /size=(\d+(?:\.\d+)?)([KMGTP])?/i) {
            my ($val, $unit) = ($1, uc($2 // "B"));
            my %mult = ("B" => 1/(1024**3), "K" => 1/(1024**2), "M" => 1/1024, "G" => 1, "T" => 1024, "P" => 1048576);
            use POSIX qw(ceil);
            print ceil($val * ($mult{$unit} // 1));
        } else {
            print 0;
        }
    ' "$disk_conf"
}

echo -e "${GREEN}[5/6] Verificando redimensionamento de disco...${NC}"
CURRENT_DISK_SIZE_GB=$(get_virtio0_size_gb)

if (( DISK_SIZE > CURRENT_DISK_SIZE_GB && CURRENT_DISK_SIZE_GB > 0 )); then
    echo -e "Sincronizando dados em disco antes do redimensionamento..."
    sync
    echo -e "Expandindo disco de ${CURRENT_DISK_SIZE_GB}G para ${DISK_SIZE}G..."
    RESIZE_OK=0
    for attempt in 1 2 3; do
        qm resize "$VM_ID" virtio0 "${DISK_SIZE}G" >/dev/null || true
        NEW_DISK_SIZE_GB=$(get_virtio0_size_gb)
        if (( NEW_DISK_SIZE_GB >= DISK_SIZE )); then
            RESIZE_OK=1
            break
        fi
        echo -e "${YELLOW}Aviso: tentativa ${attempt}/3 de redimensionamento falhou ou expirou (timeout de I/O). Aguardando storage...${NC}"
        sync
        sleep 5
    done

    if (( RESIZE_OK == 0 )); then
        VOL_PATH=$(pvesm path "$DISK_PATH" 2>/dev/null || true)
        if [[ -n "$VOL_PATH" && -f "$VOL_PATH" ]] && command -v qemu-img >/dev/null 2>&1; then
            echo -e "${YELLOW}Aplicando fallback direto com qemu-img resize (contornando timeout curto do Proxmox)...${NC}"
            case "$VOL_PATH" in
                *.qcow2) qemu-img resize -f qcow2 "$VOL_PATH" "${DISK_SIZE}G" ;;
                *.raw)   qemu-img resize -f raw "$VOL_PATH" "${DISK_SIZE}G" ;;
                *)       qemu-img resize "$VOL_PATH" "${DISK_SIZE}G" ;;
            esac
            sync
            qm rescan --vmid "$VM_ID" >/dev/null
            NEW_DISK_SIZE_GB=$(get_virtio0_size_gb)
            if (( NEW_DISK_SIZE_GB >= DISK_SIZE )); then
                RESIZE_OK=1
            fi
        fi
    fi

    if (( RESIZE_OK == 0 )); then
        echo -e "${RED}Erro: não foi possível redimensionar o disco virtio0 da VM $VM_ID para ${DISK_SIZE}G.${NC}" >&2
        exit 1
    fi
elif (( DISK_SIZE == CURRENT_DISK_SIZE_GB )); then
    echo -e "O disco já possui o tamanho solicitado (${CURRENT_DISK_SIZE_GB} GB). Nenhum redimensionamento necessário."
elif (( CURRENT_DISK_SIZE_GB > 0 )); then
    echo -e "${YELLOW}Aviso: A imagem base importada possui ${CURRENT_DISK_SIZE_GB} GB e o tamanho solicitado foi ${DISK_SIZE} GB.${NC}"
    echo -e "${YELLOW}O Proxmox VE não suporta redução de tamanho de disco (shrinking).${NC}"
    echo -e "${YELLOW}O tamanho do disco será mantido em ${CURRENT_DISK_SIZE_GB} GB.${NC}"
else
    # Fallback caso não seja possível ler o tamanho atual via qm config
    sync
    qm resize "$VM_ID" virtio0 "${DISK_SIZE}G" >/dev/null 2>&1 || true
fi

echo -e "\n${GREEN}=== Revisão das Configurações ===${NC}"
qm config "$VM_ID"
echo -e "------------------------------------------------"

# 5. Confirmação Final
while true; do
    read -r -p "Deseja converter a VM em Template agora? (s/n): " CONFIRM
    if [[ "$CONFIRM" =~ ^[sSnN]$ ]]; then
        break
    fi
    echo -e "${RED}Erro: responda somente s ou n.${NC}"
done

if [[ "$CONFIRM" == "s" || "$CONFIRM" == "S" ]]; then
    echo -e "${GREEN}[6/6] Convertendo para Template...${NC}"
    qm template "$VM_ID"
    echo -e "${GREEN}Sucesso! Template $VM_ID criado.${NC}"
else
    echo -e "\n${GREEN}A VM $VM_ID foi criada com sucesso, mas NÃO foi convertida em template.${NC}"
    echo -e "Para finalizar a configuração antes de converter, acesse a interface (GUI) do Proxmox:"
    echo -e "--------------------------------------------------------------------------------------"
    echo -e "1. Selecione a VM criada (${GREEN}$VM_ID${NC}) e vá até a aba ${GREEN}Cloud-Init${NC}."
    echo -e "2. Preencha os campos conforme necessário:"
    echo -e "   - ${GREEN}User${NC}: opc (O usuário padrão da Oracle Cloud / Oracle Linux)"
    echo -e "   - ${GREEN}Password${NC}: sua_senha (Senha do Servidor)"
    echo -e "   - ${GREEN}DNS Servers${NC}: IPs dos servidores DNS separados por espaço (ex: 10.10.10.1 10.10.10.2)"
    echo -e "   - ${GREEN}SSH Public Key${NC}: Cole sua chave id_rsa.pub (Se for mais de uma, cole uma abaixo da outra)"
    echo -e "   - ${GREEN}IP Config${NC}: Geralmente deixamos em DHCP para o template"
    echo -e "3. ${GREEN}**ATENÇÃO**${NC} - Clique em ${GREEN}Regenerate Image${NC} para salvar as configurações do Cloud-Init."
    echo -e "4. Ligue a VM e acesse via Console (noVNC) ou SSH (com a chave cadastrada)."
    echo -e "5. Copie e execute o script de limpeza correspondente (${GREEN}oracle_versions_clean.sh${NC}):"
    echo -e "   (Dica: Para colar usando o editor nano, instale-o antes com: ${GREEN}sudo dnf install -y nano${NC})"
    echo -e "   ${GREEN}$ unset HISTFILE && history -c && sudo bash oracle_versions_clean.sh${NC}"
    echo -e "   (O script instala o qemu-guest-agent, reseta machine-id, limpa logs/histórico e desliga a VM)"
    echo -e "6. Com a VM desligada, clique com o botão direito na VM e selecione ${GREEN}Convert to Template${NC}."
    echo -e "--------------------------------------------------------------------------------------"
fi
