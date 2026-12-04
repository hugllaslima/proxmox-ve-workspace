# ☁️ Scripts de Template Cloud-Init

Este diretório contém scripts para automatizar a criação de templates de máquinas virtuais (VMs) utilizando Cloud-Init no Proxmox VE (totalmente compatível com as versões **7.x.x**, **8.x.x** e **9.x.x**).

## 🚀 Principais Funcionalidades e Validações em Tempo Real

Todos os scripts contam com validações automáticas durante a execução:

* **Compatibilidade Ampla (Proxmox VE 7.x.x, 8.x.x e 9.x.x):** Suporte nativo em todas as versões sem necessidade de alterações ou pacotes extras.
* **Validação de ID em Tempo Real:** Garante que o ID informado seja numérico (100 a 999999999) e consulta o cluster (`pvesh get /cluster/resources --type vm`) para impedir duplicidade de IDs no ambiente.
* **Nome Padrão do Template (Tecla 'Enter'):** O usuário pode apenas teclar `Enter` no prompt de nome para adotar o nome padrão sugerido para a distribuição (ex: `debian-12-template`, `ubuntu-24-04-template`) ou digitar um nome personalizado validado em tempo real.
* **Validação de Storage em Tempo Real:** 
  - Lista os storages disponíveis e seus status.
  - Valida se o storage digitado existe e se está ativo (`active`).
  - Consulta a API Proxmox (`/storage/<nome>`) para certificar que o storage possui suporte a discos de máquina virtual (`content: images`), emitindo alerta imediato caso não suporte.
* **Detecção Dinâmica do Volume de Disco:** Identifica o identificador exato criado pelo `qm importdisk` a partir da chave `unused0` da VM, garantindo funcionamento transparente em storages do tipo **Diretório, NFS, CIFS, LVM, LVM-Thin, ZFS e Ceph/RBD**.
* **Validação e Redimensionamento Inteligente (Proteção contra Shrinking e Timeout de I/O):** O script detecta automaticamente o tamanho virtual da imagem original importada. Se o usuário solicitar um tamanho maior, o script sincroniza o cache em disco (`sync`), expande o disco com retentativas e verificação real do tamanho final (além de fallback direto via `qemu-img resize` + `qm rescan` em storages de arquivo caso o timeout curto do Proxmox VE 8 expire). Se o usuário solicitar um tamanho menor ou igual ao da imagem base (como nos casos de imagens que já vêm com 37 GB, ex: Oracle Linux), o script mantém o tamanho original e avisa amigavelmente, impedindo que o Proxmox retorne o erro fatal `shrinking disks is not supported`.
* **Resumo e Confirmação Prévia:** Antes de disparar qualquer download de imagem ou criação de recursos no Proxmox, o script exibe uma tela de resumo com todas as opções selecionadas (ID, Nome, Storage e Tamanho do disco) e solicita confirmação explícita (`s/n`), permitindo cancelar a operação sem nenhum impacto no ambiente caso algum dado tenha sido digitado incorretamente.
* **Instruções Pós-Criação Atualizadas:** Caso o usuário opte por não converter o template de imediato, o script apresenta as instruções detalhadas de configuração (incluindo formato de DNS com espaços) e o comando exato de execução do script de sanitização correspondente em `cleanup-images/`.
* **Tratamento Global de Erros:** Execução segura via `set -Eeuo pipefail` e `trap ERR`, alertando em qual linha o comando falhou e se a VM foi criada parcialmente.

## ⚙️ Configuração Padrão de Hardware

Os scripts provisionam automaticamente os recursos de hardware das máquinas virtuais no momento da criação. Abaixo estão os valores definidos em código (exceto o disco, que é sugerido e pode ser alterado durante a execução interativa do script):

| Sistema Operacional (Família de Scripts) | Nome Padrão do Template (Tecla 'Enter') | Núcleos de vCPU (vCores) Alocados | Memória RAM Padrão | Espaço de Armazenamento Sugerido (Interativo) |
| :--- | :--- | :--- | :--- | :--- |
| **Alma Linux 9** (`alma_linux_9_template.sh`) | `alma-linux-9-template` | 2 vCPU | 2 GB (2048 MB) | 20 GB |
| **Alma Linux 10** (`alma_linux_10_template.sh`) | `alma-linux-10-template` | 2 vCPU | 2 GB (2048 MB) | 20 GB |
| **Alpine Linux** (`alpine_linux_template.sh`) | `alpine-linux-template` | 1 vCPU | 1 GB (1024 MB) | 5 GB |
| **CentOS Stream 9** (`centos_stream_9_template.sh`) | `centos-stream-9-template` | 2 vCPU | 2 GB (2048 MB) | 20 GB |
| **Debian 10** (`debian_10_template.sh`) | `debian-10-template` | 2 vCPU | 2 GB (2048 MB) | 20 GB |
| **Debian 11** (`debian_11_template.sh`) | `debian-11-template` | 2 vCPU | 2 GB (2048 MB) | 20 GB |
| **Debian 12** (`debian_12_template.sh`) | `debian-12-template` | 2 vCPU | 2 GB (2048 MB) | 20 GB |
| **Debian 13** (`debian_13_template.sh`) | `debian-13-template` | 2 vCPU | 2 GB (2048 MB) | 20 GB |
| **Oracle Linux 8** (`oracle_linux_8_template.sh`) | `oracle-linux-8-template` | 2 vCPU | 2 GB (2048 MB) | 40 GB (Base: 37 GB) |
| **Oracle Linux 9** (`oracle_linux_9_template.sh`) | `oracle-linux-9-template` | 2 vCPU | 2 GB (2048 MB) | 40 GB (Base: 37 GB) |
| **Oracle Linux 10** (`oracle_linux_10_template.sh`) | `oracle-linux-10-template` | 2 vCPU | 2 GB (2048 MB) | 40 GB (Base: 37 GB) |
| **Red Hat Enterprise Linux 8** (`rhel_8_template.sh`) | `rhel-8-template` | 2 vCPU | 2 GB (2048 MB) | 20 GB |
| **Red Hat Enterprise Linux 9** (`rhel_9_template.sh`) | `rhel-9-template` | 2 vCPU | 2 GB (2048 MB) | 20 GB |
| **Rocky Linux 9** (`rocky_linux_9_template.sh`) | `rocky-linux-9-template` | 2 vCPU | 2 GB (2048 MB) | 20 GB |
| **Rocky Linux 10** (`rocky_linux_10_template.sh`) | `rocky-linux-10-template` | 2 vCPU | 2 GB (2048 MB) | 20 GB |
| **Ubuntu 20.04** (`ubuntu_20_04_template.sh`) | `ubuntu-20-04-template` | 2 vCPU | 2 GB (2048 MB) | 20 GB |
| **Ubuntu 22.04** (`ubuntu_22_04_template.sh`) | `ubuntu-22-04-template` | 2 vCPU | 2 GB (2048 MB) | 20 GB |
| **Ubuntu 24.04** (`ubuntu_24_04_template.sh`) | `ubuntu-24-04-template` | 2 vCPU | 2 GB (2048 MB) | 20 GB |
| **Ubuntu 26.04** (`ubuntu_26_04_template.sh`) | `ubuntu-26-04-template` | 2 vCPU | 2 GB (2048 MB) | 20 GB |

## 🔧 Alterando vCPU e Memória

Se você desejar que o template seja criado com valores diferentes de CPU e Memória, basta abrir o script desejado com um editor de texto (ex: `nano script.sh`) e alterar os valores `2048` e `2` na linha que contém o comando de criação. Exemplo:

```bash
 qm create "$VM_ID" --name "$VM_NAME" --memory 4096 --cores 4 ...
```

> 💡 **Tipo de Processador (CPU Type: `host`) e Compatibilidade `x86-64-v2` vs `x86-64-v3`:**
> - **Geração 9** (**Oracle Linux 9**, **RHEL 9**, **AlmaLinux 9**, **Rocky Linux 9** e **CentOS Stream 9**): exigem suporte à microarquitetura **x86-64-v2** (SSE4.2, POPCNT — compatível com servidores Intel Xeon a partir da série 5500/5600 Westmere e mais novos).
> - **Geração 10** (**Oracle Linux 10**, **Rocky Linux 10** e **AlmaLinux 10** padrão): exigem **x86-64-v3** (AVX2, BMI1/2, FMA — Intel Haswell / Xeon E5 v3+ ou AMD Ryzen/EPYC). Em servidores com CPU moderna (`x86-64-v3`), os scripts `alma_linux_10_template.sh`, `oracle_linux_10_template.sh` e `rocky_linux_10_template.sh` seguem direto para a imagem padrão. Em CPUs mais antigas (`x86-64-v2`, como Intel Xeon E5620):
>   - `alma_linux_10_template.sh` oferece automaticamente a imagem oficial **`AlmaLinux 10 x86_64_v2`** (que roda perfeitamente em CPUs antigas e modernas).
>   - `rocky_linux_10_template.sh` e `oracle_linux_10_template.sh` alertam que **Rocky 10 e Oracle 10 não possuem build `x86_64_v2`** e recomendam os scripts da versão 9 (`rocky_linux_9_template.sh` / `oracle_linux_9_template.sh`) ou `alma_linux_10_template.sh`.
> - Todos os scripts das gerações 9 e 10 configuram nativamente `--cpu host`, garantindo máxima performance e evitando erros de `Kernel Panic` causados pelo processador virtual padrão (`kvm64`).

---

## 📅 Ciclo de Vida e Validade do Suporte dos Templates (EOL)

A tabela abaixo resume as datas oficiais de validade (End-of-Life / fim do suporte de segurança) de cada sistema operacional contemplado pelos templates deste diretório:

| Sistema Operacional (Script) | Status Atual | Fim do Suporte Padrão / Ativo | Fim do Suporte LTS / Segurança (Estendido) | Requisito Mínimo de CPU |
| :--- | :--- | :--- | :--- | :--- |
| **AlmaLinux 9** (`alma_linux_9_template.sh`) | 🟢 Ativo | 31/05/2027 | **31/05/2032** | `x86-64-v2` |
| **AlmaLinux 10** (`alma_linux_10_template.sh`) | 🟢 Ativo | 31/05/2030 | **31/05/2035** | `x86-64-v2` *(variante v2)* ou `x86-64-v3` |
| **Alpine Linux 3.21** (`alpine_linux_template.sh`) | 🔴 EOL (ramo 3.21) | — | **01/11/2026** *(ramo 3.21; atualizar para ramo 3.22+ quando desejado)* | `x86-64` |
| **CentOS Stream 9** (`centos_stream_9_template.sh`) | 🟢 Ativo | — | **31/05/2027** *(upstream contínuo do RHEL 9)* | `x86-64-v2` |
| **Debian 10 (Buster)** (`debian_10_template.sh`) | ⚫ EOL / Arquivado | 10/09/2022 | 30/06/2024 *(LTS encerrado; `archive.debian.org`; ELTS comercial até 30/06/2029)* | `x86-64` |
| **Debian 11 (Bullseye)** (`debian_11_template.sh`) | ⚫ EOL / Arquivado | 14/08/2024 | 31/08/2026 *(LTS encerrado; `archive.debian.org`; ELTS comercial até 30/06/2031)* | `x86-64` |
| **Debian 12 (Bookworm)** (`debian_12_template.sh`) | 🟡 Apenas LTS | 11/07/2026 | **30/06/2028** *(LTS; ELTS comercial até 30/06/2033)* | `x86-64` |
| **Debian 13 (Trixie)** (`debian_13_template.sh`) | 🟢 Ativo (Estável) | 09/08/2028 | **30/06/2030** *(LTS; ELTS comercial até 30/06/2035)* | `x86-64` |
| **Oracle Linux 8** (`oracle_linux_8_template.sh`) | 🟢 Ativo (Manutenção) | 31/07/2029 | 31/07/2032 *(Extended Support pago)* | `x86-64` |
| **Oracle Linux 9** (`oracle_linux_9_template.sh`) | 🟢 Ativo | 30/06/2032 | 30/06/2035 *(Extended Support pago)* | `x86-64-v2` |
| **Oracle Linux 10** (`oracle_linux_10_template.sh`) | 🟢 Ativo | 30/06/2035 | 30/06/2038 *(Extended Support pago)* | `x86-64-v3` |
| **RHEL 8** (`rhel_8_template.sh`) | 🟡 Manutenção (Comercial) | 31/05/2029 | 31/05/2033 *(ELS pago)* | `x86-64` |
| **RHEL 9** (`rhel_9_template.sh`) | 🟢 Ativo (Comercial) | 31/05/2032 | 31/05/2036 *(ELS pago)* | `x86-64-v2` |
| **Rocky Linux 9** (`rocky_linux_9_template.sh`) | 🟢 Ativo | 31/05/2027 | **31/05/2032** | `x86-64-v2` |
| **Rocky Linux 10** (`rocky_linux_10_template.sh`) | 🟢 Ativo | 31/05/2030 | **31/05/2035** | `x86-64-v3` |
| **Ubuntu 20.04 LTS** (`ubuntu_20_04_template.sh`) | 🟡 Apenas ESM (Ubuntu Pro) | 31/05/2025 | **23/04/2030** *(requer Ubuntu Pro / gratuito até 5 máquinas pessoais)* | `x86-64` |
| **Ubuntu 22.04 LTS** (`ubuntu_22_04_template.sh`) | 🟢 Ativo | 31/05/2027 | **09/04/2032** *(via Ubuntu Pro ESM)* | `x86-64` |
| **Ubuntu 24.04 LTS** (`ubuntu_24_04_template.sh`) | 🟢 Ativo | 31/05/2029 | **31/05/2036** *(via Ubuntu Pro ESM)* | `x86-64` |
| **Ubuntu 26.04 LTS** (`ubuntu_26_04_template.sh`) | 🟢 Ativo | 29/05/2031 | **23/04/2036** *(via Ubuntu Pro ESM)* | `x86-64` |

> 📌 **Nota sobre compatibilidade da variante `AlmaLinux 10 (x86_64_v2)`:**
> - **Entre servidores Proxmox:** Roda tanto em hardware antigo (ex: Intel Xeon E5620) quanto em servidores modernos, permitindo backup/restore livre entre nós heterogêneos.
> - **Pacotes e softwares:** Possui repositórios oficiais completos do AlmaLinux 10 `x86_64_v2` e funciona normalmente para ferramentas padrão (Ansible, Docker, Nginx, PostgreSQL, Python, Zabbix). Apenas binários proprietários de terceiros compilados exclusivamente para RHEL 10 `x86-64-v3` (sem versão `v2`) podem não ser compatíveis em CPUs sem AVX2.

---

## 📂 Estrutura de Diretórios

```text
scripts-template-cloud-init/
├── alma_linux_9_template.sh
├── alma_linux_10_template.sh
├── alpine_linux_template.sh
├── centos_stream_9_template.sh
├── debian_10_template.sh
├── debian_11_template.sh
├── debian_12_template.sh
├── debian_13_template.sh
├── oracle_linux_8_template.sh
├── oracle_linux_9_template.sh
├── oracle_linux_10_template.sh
├── rhel_8_template.sh
├── rhel_9_template.sh
├── rocky_linux_9_template.sh
├── rocky_linux_10_template.sh
├── ubuntu_20_04_template.sh
├── ubuntu_22_04_template.sh
├── ubuntu_24_04_template.sh
├── ubuntu_26_04_template.sh
├── cleanup-images/
│   ├── alpine_versions_clean.sh
│   ├── debian_versions_clean.sh
│   ├── oracle_versions_clean.sh
│   ├── rhel_versions_clean.sh
│   ├── ubuntu_versions_clean.sh
│   └── README.md
└── README.md
```

## 🎯 Scripts Disponíveis

| Script | Descrição | Imagem Base |
| :--- | :--- | :--- |
| `alma_linux_9_template.sh` | Cria um template do AlmaLinux 9. | `AlmaLinux-9-GenericCloud-latest.x86_64.qcow2` |
| `alma_linux_10_template.sh` | Cria um template do AlmaLinux 10 (suporta `x86_64` v3 e `x86_64_v2`). | `AlmaLinux-10-GenericCloud-latest.x86_64*.qcow2` |
| `alpine_linux_template.sh` | Cria um template do Alpine Linux (leve/rápido). | `nocloud_alpine-3.21.2-x86_64-bios-cloudinit-r0.qcow2` |
| `centos_stream_9_template.sh` | Cria um template do CentOS Stream 9. | `CentOS-Stream-GenericCloud-9-latest.x86_64.qcow2` |
| `debian_10_template.sh` | Cria um template do Debian 10 (Buster). | `debian-10-generic-amd64.qcow2` |
| `debian_11_template.sh` | Cria um template do Debian 11 (Bullseye). | `debian-11-generic-amd64.qcow2` |
| `debian_12_template.sh` | Cria um template do Debian 12 (Bookworm). | `debian-12-generic-amd64.qcow2` |
| `debian_13_template.sh` | Cria um template do Debian 13 (Trixie). | `debian-13-generic-amd64.qcow2` |
| `oracle_linux_8_template.sh` | Cria um template do Oracle Linux 8. | `OL8U10_x86_64-kvm-b287.qcow2` |
| `oracle_linux_9_template.sh` | Cria um template do Oracle Linux 9. | `OL9U8_x86_64-kvm-b293.qcow2` |
| `oracle_linux_10_template.sh` | Cria um template do Oracle Linux 10. | `OL10U1_x86_64-kvm-b291.qcow2` |
| `rhel_8_template.sh` | Cria um template do Red Hat Enterprise Linux 8. | `rhel-8.9-x86_64-kvm.qcow2` |
| `rhel_9_template.sh` | Cria um template do Red Hat Enterprise Linux 9. | `rhel-9.4-x86_64-kvm.qcow2` |
| `rocky_linux_9_template.sh` | Cria um template do Rocky Linux 9. | `Rocky-9-GenericCloud.latest.x86_64.qcow2` |
| `rocky_linux_10_template.sh` | Cria um template do Rocky Linux 10. | `Rocky-10-GenericCloud-Base.latest.x86_64.qcow2` |
| `ubuntu_20_04_template.sh` | Cria um template do Ubuntu Server 20.04 (Focal Fossa). | `focal-server-cloudimg-amd64.img` |
| `ubuntu_22_04_template.sh` | Cria um template do Ubuntu Server 22.04 (Jammy Jellyfish). | `jammy-server-cloudimg-amd64.img` |
| `ubuntu_24_04_template.sh` | Cria um template do Ubuntu Server 24.04 (Noble Numbat). | `noble-server-cloudimg-amd64.img` |
| `ubuntu_26_04_template.sh` | Cria um template do Ubuntu Server 26.04 LTS (Resolute Raccoon). | `resolute-server-cloudimg-amd64.img` |

### 1. `alma_linux_9_template.sh`

- **Função**:
  Automatiza a criação de um template de máquina virtual (VM) AlmaLinux 9 utilizando Cloud-Init no Proxmox VE. 

- **Quando Utilizar**:
  Sempre que precisar de um sistema operacional robusto e 100% binário-compatível com RHEL 9 para implantações corporativas, servidores web ou laboratórios.

- **Recursos Principais**:
  - Download automático da imagem oficial genérica `AlmaLinux-9-GenericCloud-latest.x86_64.qcow2`.
  - Configuração interativa do ID, Nome, Storage e Tamanho do disco da VM.
  - Ajuste automático das configurações de hardware para o Cloud-Init.
  - Instruções integradas de pós-instalação para comandos `dnf` e limpeza do sistema.

- **Como Utilizar**:
  1. **Tornar o script executável**:
     ```bash
     chmod +x alma_linux_9_template.sh
     ```
  2. **Executar no nó Proxmox**:
     ```bash
     ./alma_linux_9_template.sh
     ```
  3. Siga as instruções interativas na tela.

### 2. `alpine_linux_template.sh`

- **Função**:
  Automatiza a criação de um template de máquina virtual (VM) Alpine Linux utilizando Cloud-Init no Proxmox VE. 

- **Quando Utilizar**:
  Sempre que precisar de uma máquina virtual incrivelmente leve, rápida e segura (baseada em musl libc e BusyBox) para rodar containers, proxies ou serviços minimalistas.

- **Recursos Principais**:
  - Download automático da imagem Cloud-Init (`nocloud_alpine-3.21.2-x86_64-bios-cloudinit-r0.qcow2`).
  - Configuração da VM otimizada para recursos baixos: **1 CPU e 1GB de RAM**.
  - Permite a expansão do disco (recomendado: 5GB).
  - Instruções de pós-instalação para comandos `apk` (gerenciador de pacotes do Alpine) e configuração do QEMU Guest Agent.

> ⚠️ **IMPORTANTE — Particularidades do Alpine Linux para Acesso SSH (Termius/OpenSSH), `sudo` e Ansible/AWX:**
> Diferente de Ubuntu, Debian e RHEL/Oracle, a imagem `nocloud_alpine` possui comportamentos específicos no 1º boot:
> - **Sem `sudo` e sem `bash` por padrão:** o Alpine utiliza `/bin/sh` (`ash`) e `doas`/`root`.
> - **Bloqueio de SSH / erro `end of file` no Termius:** o OpenSSH padrão do Alpine vem compilado **sem PAM**; se a conta criada pelo Cloud-Init ficar com `!` no `/etc/shadow` ou se as chaves do servidor SSH ainda não tiverem sido geradas, a conexão SSH é encerrada imediatamente (`closed with error: end of file` ou `Permission denied`).
> - **Como liberar o acesso SSH/Termius no 1º boot:**
>   1. Defina uma **Password** na aba **Cloud-Init** (além do **User** e da **SSH Public Key**) e clique em **Regenerate Image** antes de ligar a VM.
>   2. Abra o **Console do Proxmox** (recomendado **`xterm.js`**, que permite colar com `Ctrl+Shift+V`), faça login e vire `root` (`doas sh` ou `su -`).
>   3. Execute como `root`:
>      ```sh
>      ssh-keygen -A
>      sed -i 's/^<usuario>:!:/<usuario>:*:/' /etc/shadow
>      rc-service sshd restart
>      apk add sudo
>      ```
>      *(Substitua `<usuario>` pelo nome definido no Cloud-Init, ex.: `ansible` ou `alpine`.)*
>   4. Agora o acesso via **Termius/SSH com sua chave** funcionará normalmente. Em seguida, execute a limpeza com **`sh`** (sem `bash` e sem `history -c`, pois o `ash` do Alpine não suporta `-c` e apenas imprime o histórico):
>      ```sh
>      unset HISTFILE && sudo sh alpine_versions_clean.sh
>      ```
>      *(O script `alpine_versions_clean.sh` também instala `openssh-server-pam` com `UsePAM yes` e `PasswordAuthentication no`, além do `sudo`, para que os futuros clones funcionem diretamente com chaves SSH e Ansible/AWX.)*

- **Como Utilizar**:
  1. **Tornar o script executável**:
     ```bash
     chmod +x alpine_linux_template.sh
     ```
  2. **Executar no nó Proxmox**:
     ```bash
     ./alpine_linux_template.sh
     ```
  3. Siga as instruções interativas na tela.

### 3. `centos_stream_9_template.sh`

- **Função**:
  Automatiza a criação de um template de máquina virtual (VM) CentOS Stream 9 utilizando Cloud-Init no Proxmox VE. 

- **Quando Utilizar**:
  Sempre que precisar provisionar rapidamente um ambiente Enterprise Linux que serve como "upstream" para o RHEL 9 (ideal para testar novidades do ecossistema Red Hat).

- **Recursos Principais**:
  - Download automático da imagem oficial genérica `CentOS-Stream-GenericCloud-9-latest.x86_64.qcow2`.
  - Configuração interativa do ID, Nome, Storage e Tamanho do disco da VM.
  - Ajuste automático das configurações de hardware para o Cloud-Init.
  - Instruções integradas (com comandos `dnf`) de pré-configuração (GUI).

- **Como Utilizar**:
  1. **Tornar o script executável**:
     ```bash
     chmod +x centos_stream_9_template.sh
     ```
  2. **Executar no nó Proxmox**:
     ```bash
     ./centos_stream_9_template.sh
     ```
  3. Siga as instruções interativas na tela.

### 4. `debian_10_template.sh`

- **Função**:
  Automatiza a criação de um template de máquina virtual (VM) Debian 10 (Buster) utilizando Cloud-Init no Proxmox VE. 

- **Quando Utilizar**:
  Para provisionar VMs baseadas no Debian 10 (legado) com agilidade usando Cloud-Init, útil para compatibilidade de sistemas mais antigos.

- **Recursos Principais**:
  - Download automático da imagem oficial `debian-10-generic-amd64.qcow2`.
  - Configuração interativa do ID, Nome, Storage e Tamanho do disco da VM.
  - Ajuste automático das configurações de hardware para o Cloud-Init.
  - Instruções integradas de pré-configuração (GUI) para definição de senhas e chaves SSH.

- **Como Utilizar**:
  1. **Tornar o script executável**:
     ```bash
     chmod +x debian_10_template.sh
     ```
  2. **Executar no nó Proxmox**:
     ```bash
     ./debian_10_template.sh
     ```
  3. Siga as instruções interativas na tela.

### 5. `debian_11_template.sh`

- **Função**:
  Automatiza a criação de um template de máquina virtual (VM) Debian 11 (Bullseye) utilizando Cloud-Init no Proxmox VE. 

- **Quando Utilizar**:
  Para provisionar VMs baseadas no Debian 11 (legado/estável) com agilidade usando Cloud-Init.

- **Recursos Principais**:
  - Download automático da imagem oficial `debian-11-generic-amd64.qcow2`.
  - Configuração interativa do ID, Nome, Storage e Tamanho do disco da VM.
  - Ajuste automático das configurações de hardware para o Cloud-Init.
  - Instruções integradas de pré-configuração (GUI) para definição de senhas e chaves SSH.

- **Como Utilizar**:
  1. **Tornar o script executável**:
     ```bash
     chmod +x debian_11_template.sh
     ```
  2. **Executar no nó Proxmox**:
     ```bash
     ./debian_11_template.sh
     ```
  3. Siga as instruções interativas na tela.

### 6. `debian_12_template.sh`

- **Função**:
  Automatiza a criação de um template de máquina virtual (VM) Debian 12 (Bookworm) utilizando Cloud-Init no Proxmox VE. 

- **Quando Utilizar**:
  Sempre que precisar criar uma base estável do Debian 12 para clonagem rápida via Cloud-Init.

- **Recursos Principais**:
  - Download automático da imagem oficial `debian-12-generic-amd64.qcow2`.
  - Configuração interativa do ID, Nome, Storage e Tamanho do disco da VM.
  - Ajuste automático das configurações de hardware e rede para o Cloud-Init.
  - Instruções integradas de pré-configuração (GUI).

- **Como Utilizar**:
  1. **Tornar o script executável**:
     ```bash
     chmod +x debian_12_template.sh
     ```
  2. **Executar no nó Proxmox**:
     ```bash
     ./debian_12_template.sh
     ```
  3. Siga as instruções interativas na tela.

### 7. `debian_13_template.sh`

- **Função**:
  Automatiza a criação de um template de máquina virtual (VM) Debian 13 (Trixie) utilizando Cloud-Init no Proxmox VE. 

- **Quando Utilizar**:
  Sempre que precisar criar uma base limpa do Debian 13 para clonagem rápida via Cloud-Init no Proxmox.

- **Recursos Principais**:
  - Download automático da imagem oficial `debian-13-generic-amd64.qcow2`.
  - Configuração interativa do ID, Nome, Storage e Tamanho do disco da VM.
  - Ajuste automático das configurações de hardware e rede para o Cloud-Init.
  - Instruções integradas de pré-configuração (GUI) caso o usuário opte por não converter em template imediatamente.

- **Como Utilizar**:
  1. **Tornar o script executável**:
     ```bash
     chmod +x debian_13_template.sh
     ```
  2. **Executar no nó Proxmox**:
     ```bash
     ./debian_13_template.sh
     ```
  3. Siga as instruções interativas na tela.

### 8. `oracle_linux_8_template.sh`

- **Função**:
  Automatiza a criação de um template de máquina virtual (VM) Oracle Linux 8 utilizando Cloud-Init no Proxmox VE. 

- **Quando Utilizar**:
  Sempre que precisar de um ambiente Enterprise Linux robusto baseado na geração 8, comumente exigido por versões específicas de bancos de dados ou softwares corporativos legados.

- **Recursos Principais**:
  - Download automático da imagem oficial genérica `OL8U10_x86_64-kvm-b287.qcow2`.
  - Configuração interativa do ID, Nome, Storage e Tamanho do disco da VM.
  - Ajuste automático das configurações de hardware para o Cloud-Init.
  - Instruções integradas de pós-instalação para comandos `dnf` e limpeza do sistema.

- **Como Utilizar**:
  1. **Tornar o script executável**:
     ```bash
     chmod +x oracle_linux_8_template.sh
     ```
  2. **Executar no nó Proxmox**:
     ```bash
     ./oracle_linux_8_template.sh
     ```
  3. Siga as instruções interativas na tela.

### 9. `oracle_linux_9_template.sh`

- **Função**:
  Automatiza a criação de um template de máquina virtual (VM) Oracle Linux 9 utilizando Cloud-Init no Proxmox VE. 

- **Quando Utilizar**:
  Sempre que precisar de um ambiente Enterprise Linux robusto, otimizado para bancos de dados Oracle ou como uma alternativa sólida e gratuita ao RHEL.

- **Recursos Principais**:
  - Download automático da imagem oficial genérica `OL9U8_x86_64-kvm-b293.qcow2`.
  - Configuração interativa do ID, Nome, Storage e Tamanho do disco da VM.
  - Ajuste automático das configurações de hardware para o Cloud-Init.
  - Instruções integradas de pós-instalação para comandos `dnf` e limpeza do sistema.

- **Como Utilizar**:
  1. **Tornar o script executável**:
     ```bash
     chmod +x oracle_linux_9_template.sh
     ```
  2. **Executar no nó Proxmox**:
     ```bash
     ./oracle_linux_9_template.sh
     ```
  3. Siga as instruções interativas na tela.

### 10. `rhel_8_template.sh`

- **Função**:
  Automatiza a criação de um template de máquina virtual (VM) Red Hat Enterprise Linux 8 utilizando Cloud-Init no Proxmox VE. 

- **Quando Utilizar**:
  Sempre que precisar provisionar um ambiente Enterprise Linux corporativo oficial para produção baseado na versão 8.

- **Recursos Principais**:
  - Tenta o download automático da imagem (pode requerer download manual dependendo da sua conta/token Red Hat).
  - Configuração interativa do ID, Nome, Storage e Tamanho do disco da VM.
  - Ajuste automático das configurações de hardware para o Cloud-Init.
  - Instruções integradas (com comandos `dnf` e `subscription-manager`) de pré-configuração (GUI).

- **Como Utilizar**:
  1. **Tornar o script executável**:
     ```bash
     chmod +x rhel_8_template.sh
     ```
  2. **Executar no nó Proxmox**:
     ```bash
     ./rhel_8_template.sh
     ```
  3. Siga as instruções interativas na tela.

### 11. `rhel_9_template.sh`

- **Função**:
  Automatiza a criação de um template de máquina virtual (VM) Red Hat Enterprise Linux 9 utilizando Cloud-Init no Proxmox VE. 

- **Quando Utilizar**:
  Sempre que precisar provisionar rapidamente um ambiente Enterprise Linux corporativo oficial para produção.

- **Recursos Principais**:
  - Tenta o download automático da imagem (pode requerer download manual dependendo da sua conta/token Red Hat).
  - Configuração interativa do ID, Nome, Storage e Tamanho do disco da VM.
  - Ajuste automático das configurações de hardware para o Cloud-Init.
  - Instruções integradas (com comandos `dnf` e `subscription-manager`) de pré-configuração (GUI).

- **Como Utilizar**:
  1. **Tornar o script executável**:
     ```bash
     chmod +x rhel_9_template.sh
     ```
  2. **Executar no nó Proxmox**:
     ```bash
     ./rhel_9_template.sh
     ```
  3. Siga as instruções interativas na tela.

### 12. `rocky_linux_9_template.sh`

- **Função**:
  Automatiza a criação de um template de máquina virtual (VM) Rocky Linux 9 utilizando Cloud-Init no Proxmox VE. 

- **Quando Utilizar**:
  Sempre que precisar provisionar rapidamente um ambiente Enterprise Linux estável (compatível bit-a-bit com RHEL 9) para laboratórios, testes ou produção.

- **Recursos Principais**:
  - Download automático da imagem oficial genérica `Rocky-9-GenericCloud.latest.x86_64.qcow2`.
  - Configuração interativa do ID, Nome, Storage e Tamanho do disco da VM.
  - Ajuste automático das configurações de hardware para o Cloud-Init.
  - Instruções integradas (com comandos `dnf`) de pré-configuração (GUI).

- **Como Utilizar**:
  1. **Tornar o script executável**:
     ```bash
     chmod +x rocky_linux_9_template.sh
     ```
  2. **Executar no nó Proxmox**:
     ```bash
     ./rocky_linux_9_template.sh
     ```
  3. Siga as instruções interativas na tela.

### 13. `ubuntu_20_04_template.sh`

- **Função**:
  Automatiza a criação de um template de máquina virtual (VM) Ubuntu 20.04 (Focal Fossa) utilizando Cloud-Init no Proxmox VE.

- **Quando Utilizar**:
  Para projetos legados, sistemas antigos ou documentações corporativas que ainda exijam o provisionamento ágil de Ubuntu 20.04.

- **Recursos Principais**:
  - Download automático da imagem oficial `focal-server-cloudimg-amd64.img`.
  - Configuração interativa do ID, Nome, Storage e Tamanho do disco da VM.
  - Ajuste automático das configurações de hardware necessárias para o Cloud-Init.
  - Opção interativa para revisar as configurações da VM via GUI antes de converter em template.

- **Como Utilizar**:
  1. **Tornar o script executável**:
     ```bash
     chmod +x ubuntu_20_04_template.sh
     ```
  2. **Executar no nó Proxmox**:
     ```bash
     ./ubuntu_20_04_template.sh
     ```
  3. Siga as instruções interativas na tela.

### 14. `ubuntu_22_04_template.sh`

- **Função**:
  Automatiza a criação de um template de máquina virtual (VM) Ubuntu 22.04 (Jammy Jellyfish) utilizando Cloud-Init no Proxmox VE. O script gerencia o download da imagem oficial, criação da VM, importação do disco, configurações de hardware (virtio, boot, serial) e conversão final para template.

- **Quando Utilizar**:
  Ideal para provisionar rapidamente um template base do Ubuntu 22.04 pronto para ser clonado e configurado automaticamente via Cloud-Init em seu ambiente Proxmox.

- **Recursos Principais**:
  - Download automático da imagem oficial `jammy-server-cloudimg-amd64.img`.
  - Configuração interativa do ID, Nome, Storage e Tamanho do disco da VM.
  - Ajuste automático das configurações de hardware necessárias para o Cloud-Init (virtio, porta serial, etc.).
  - Opção interativa para revisar as configurações da VM via GUI antes de converter definitivamente em template.

- **Como Utilizar**:
  1. **Tornar o script executável**:
     ```bash
     chmod +x ubuntu_22_04_template.sh
     ```
  2. **Executar no nó Proxmox**:
     ```bash
     ./ubuntu_22_04_template.sh
     ```
  3. Siga as instruções interativas na tela para configurar o template.

### 15. `ubuntu_24_04_template.sh`

- **Função**:
  Automatiza a criação de um template de máquina virtual (VM) Ubuntu 24.04 (Noble Numbat) utilizando Cloud-Init no Proxmox VE.

- **Quando Utilizar**:
  Ideal para provisionar rapidamente um template base do Ubuntu 24.04 pronto para ser clonado e configurado automaticamente via Cloud-Init.

- **Recursos Principais**:
  - Download automático da imagem oficial `noble-server-cloudimg-amd64.img`.
  - Configuração interativa do ID, Nome, Storage e Tamanho do disco da VM.
  - Ajuste automático das configurações de hardware necessárias para o Cloud-Init.
  - Opção interativa para revisar as configurações da VM via GUI antes de converter definitivamente em template.

- **Como Utilizar**:
  1. **Tornar o script executável**:
     ```bash
     chmod +x ubuntu_24_04_template.sh
     ```
  2. **Executar no nó Proxmox**:
     ```bash
     ./ubuntu_24_04_template.sh
     ```
  3. Siga as instruções interativas na tela para configurar o template.

### 16. `ubuntu_26_04_template.sh`

- **Função**:
  Automatiza a criação de um template de máquina virtual (VM) Ubuntu 26.04 LTS (Resolute Raccoon) utilizando Cloud-Init no Proxmox VE.

- **Quando Utilizar**:
  Ideal para provisionar rapidamente um template base do novíssimo Ubuntu 26.04 LTS pronto para ser clonado e configurado via Cloud-Init.

- **Recursos Principais**:
  - Download automático da imagem diária oficial `resolute-server-cloudimg-amd64.img`.
  - Configuração interativa do ID, Nome, Storage e Tamanho do disco da VM.
  - Ajuste automático das configurações de hardware necessárias para o Cloud-Init.
  - Instruções de pós-instalação e sanitização do sistema via script de limpeza.

- **Como Utilizar**:
  1. **Tornar o script executável**:
     ```bash
     chmod +x ubuntu_26_04_template.sh
     ```
  2. **Executar no nó Proxmox**:
     ```bash
     ./ubuntu_26_04_template.sh
     ```
  3. Siga as instruções interativas na tela.

### 17. `alma_linux_10_template.sh`

- **Função**:
  Automatiza a criação de um template de máquina virtual (VM) AlmaLinux 10 utilizando Cloud-Init no Proxmox VE. 

- **Quando Utilizar**:
  Sempre que precisar de um sistema operacional Enterprise Linux de última geração (série 10, compatível com RHEL 10) para novos projetos ou homelab, inclusive em servidores com CPUs mais antigas usando a variante oficial `x86_64_v2`.

- **Recursos Principais**:
  - Detecção automática da CPU do servidor Proxmox: em CPUs modernas (`x86-64-v3`), segue direto para baixar a imagem padrão `x86_64`; em CPUs antigas (`x86-64-v2`, como Xeon E5620), oferece automaticamente a imagem oficial **`AlmaLinux 10 (x86_64_v2)`**.
  - Download automático da imagem oficial `AlmaLinux-10-GenericCloud-latest.x86_64*.qcow2`.
  - Configuração interativa do ID, Nome, Storage e Tamanho do disco da VM.
  - CPU configurada nativamente como `host` (`--cpu host`).
  - Instruções integradas de pós-instalação para comandos `dnf` e limpeza via `rhel_versions_clean.sh`.

- **Como Utilizar**:
  1. **Tornar o script executável**:
     ```bash
     chmod +x alma_linux_10_template.sh
     ```
  2. **Executar no nó Proxmox**:
     ```bash
     ./alma_linux_10_template.sh
     ```
  3. Siga as instruções interativas na tela.

### 18. `oracle_linux_10_template.sh`

- **Função**:
  Automatiza a criação de um template de máquina virtual (VM) Oracle Linux 10 utilizando Cloud-Init no Proxmox VE. 

- **Quando Utilizar**:
  Sempre que precisar da geração mais atual do Oracle Linux (série 10, exigindo CPU `x86-64-v3`), com kernel UEK/RHCK e agente convidado pré-instalado.

- **Recursos Principais**:
  - Detecção automática da CPU do servidor: em CPUs modernas (`x86-64-v3`), segue direto com o Oracle Linux 10; em CPUs antigas (`x86-64-v2`, como Xeon E5620), alerta que não existe build `x86_64_v2` oficial e indica `./oracle_linux_9_template.sh` ou `./alma_linux_10_template.sh`.
  - Download automático da imagem oficial `OL10U1_x86_64-kvm-b291.qcow2` (disco base de 37 GB; sugerido 40 GB).
  - Configuração interativa do ID, Nome, Storage e Tamanho do disco da VM.
  - CPU configurada nativamente como `host` (`--cpu host`) para compatibilidade `x86-64-v3`.
  - Instruções integradas de pós-instalação para comandos `dnf` e limpeza via `oracle_versions_clean.sh`.

- **Como Utilizar**:
  1. **Tornar o script executável**:
     ```bash
     chmod +x oracle_linux_10_template.sh
     ```
  2. **Executar no nó Proxmox**:
     ```bash
     ./oracle_linux_10_template.sh
     ```
  3. Siga as instruções interativas na tela.

### 19. `rocky_linux_10_template.sh`

- **Função**:
  Automatiza a criação de um template de máquina virtual (VM) Rocky Linux 10 utilizando Cloud-Init no Proxmox VE. 

- **Quando Utilizar**:
  Sempre que precisar da geração mais recente do Rocky Linux (série 10, compatível com RHEL 10 e CPU `x86-64-v3`) para laboratórios, testes ou implantações modernas.

- **Recursos Principais**:
  - Detecção automática da CPU do servidor: em CPUs modernas (`x86-64-v3`), segue direto com o Rocky Linux 10; em CPUs antigas (`x86-64-v2`, como Xeon E5620), alerta que não existe build `x86_64_v2` oficial e indica `./rocky_linux_9_template.sh` ou `./alma_linux_10_template.sh`.
  - Download automático da imagem oficial genérica `Rocky-10-GenericCloud-Base.latest.x86_64.qcow2`.
  - Configuração interativa do ID, Nome, Storage e Tamanho do disco da VM.
  - CPU configurada nativamente como `host` (`--cpu host`) para compatibilidade `x86-64-v3`.
  - Instruções integradas de pós-instalação para comandos `dnf` e limpeza via `rhel_versions_clean.sh`.

- **Como Utilizar**:
  1. **Tornar o script executável**:
     ```bash
     chmod +x rocky_linux_10_template.sh
     ```
  2. **Executar no nó Proxmox**:
     ```bash
     ./rocky_linux_10_template.sh
     ```
  3. Siga as instruções interativas na tela.

## 🧹 Limpeza e Sanitização Pré-Template

Antes de converter uma VM em template, é **obrigatório** sanitizá-la para garantir que cada clone futuro seja gerado a partir de uma imagem "virgem", sem lixo de logs, histórico de comandos ou conflitos de identidade de máquina.

Para isso, após realizar as configurações manuais descritas na seção anterior, acesse a VM — seja via **Console Web do Proxmox (noVNC)** com usuário e senha, ou via **SSH** utilizando chave pública SSH — e **execute o script de limpeza correspondente ao sistema operacional** da sua imagem. Os scripts estão localizados no diretório [`cleanup-images/`](./cleanup-images/):

| Script | Sistema Operacional |
| :--- | :--- |
| `cleanup-images/alpine_versions_clean.sh` | Alpine Linux |
| `cleanup-images/debian_versions_clean.sh` | Debian |
| `cleanup-images/oracle_versions_clean.sh` | Oracle Linux |
| `cleanup-images/rhel_versions_clean.sh` | RHEL, AlmaLinux, Rocky Linux e CentOS |
| `cleanup-images/ubuntu_versions_clean.sh` | Ubuntu |

Cada script realiza automaticamente as seguintes etapas e **desliga a VM ao final**:

- 📦 Instalação e habilitação do `qemu-guest-agent`.
- 🗑️ Limpeza dos logs do sistema e do Cloud-Init.
- 🕒 Remoção do histórico de comandos do shell.
- 🔄 Reset do `machine-id` para evitar conflitos de IP nos clones.

> 💡 Consulte o [`cleanup-images/README.md`](./cleanup-images/README.md) para mais detalhes e instruções de uso.

Após a VM ser desligada pelo script, você pode convertê-la com segurança em template via **botão direito → Convert to Template** no Proxmox.

---

## 🛡️ Pré-requisitos

- **Sistema Operacional**: Proxmox VE (suporte completo e testado nas versões **8.x.x** e **9.x.x**).
- **Acesso**: Acesso `root` no nó Proxmox VE (via Shell).
- **Conectividade**: Conexão com a internet para baixar as imagens cloud-init (Ubuntu/Debian/Rocky/AlmaLinux/Oracle).
- **Armazenamento**: Espaço suficiente no storage de destino para o disco da VM (compatível com qualquer tipo de storage: Diretório, NFS, CIFS, LVM, LVM-Thin, ZFS, Ceph).
- **Dependências do Nó**: `qm`, `pvesm`, `pvesh`, `wget`, `awk`, `grep`, `perl` e `sed` (todos instalados nativamente no Proxmox VE).

---

## 🛠️ Configurações Manuais Pós-Script (Opcional)

> 💡 **Como o Cloud-Init gerencia usuários nesses scripts?**
> Os scripts desta suíte **não injetam usuários, senhas ou chaves SSH** via código. Eles apenas preparam o hardware virtual e anexam o drive do Cloud-Init. Deixamos o template o mais genérico possível para que você possa definir credenciais diferentes para cada VM clonada. As configurações de usuário devem ser feitas diretamente na aba **Cloud-Init** do Proxmox, conforme os passos abaixo.

Se durante a execução interativa do script você optar por **NÃO** converter a VM em template imediatamente (respondendo `n` ou `N`), você terá a oportunidade de personalizar dados do Cloud-Init e instalar pacotes essenciais antes de convertê-la manualmente.

Recomendamos seguir os passos abaixo diretamente na interface web (GUI) do Proxmox com o template desligado ainda:

1. **Acesse as opções Cloud-Init**: Selecione a VM criada (ex: `9004`) e vá até a aba **Cloud-Init**.
2. **Preencha os campos conforme necessário**:
   - **User**: O nome do usuário principal que será criado nas futuras VMs clonadas. Você pode colocar qualquer nome que quiser (ex: `admin`, `seu_nome`). No entanto, se você deseja manter a compatibilidade com o padrão adotado em provedores de nuvem pública (como a AWS), sugerimos os seguintes usuários padrão:
     - **Ubuntu**: `ubuntu`
     - **Debian**: `debian`
     - **AlmaLinux**: `almalinux` *(ou `cloud-user`)*
     - **Rocky Linux**: `rocky` *(ou `cloud-user`)*
     - **CentOS Stream**: `cloud-user` *(ou `centos`)*
     - **Red Hat Enterprise Linux (RHEL)**: `cloud-user`
     - **Oracle Linux**: `opc`
     - **Alpine Linux**: `alpine`
   - **Password**: *sua_senha_forte* (senha de root/administrador do servidor).
   - **DNS Domain**: O domínio DNS que será usado para a VM (ex: `example.com` ou `domain.local`). Pode deixar em branco para usar o domínio padrão.
   - **DNS Servers**: Os servidores DNS que serão usados para a VM, **separados por espaço** (ex: `10.10.10.1 10.10.10.2` ou `8.8.8.8 1.1.1.1`). *Nota: No Proxmox VE, múltiplos IPs de DNS devem ser separados por espaço (não use vírgula).* Pode deixar em branco para herdar os servidores DNS do DHCP ou do host Proxmox VE.
   - **SSH Public Key**: Cole o conteúdo da sua chave pública (`id_rsa.pub` ou similar). Se for adicionar múltiplas chaves, cole uma abaixo da outra.
     > 🔐 **IMPORTANTE — Acesso SSH vs Console nas Imagens Cloud-Init:**
     > Praticamente **todas as imagens oficiais Cloud-Init** (Ubuntu, Debian, RHEL, AlmaLinux, Rocky Linux, Oracle Linux) vêm de fábrica com o login SSH por senha desabilitado (`PasswordAuthentication no`) por motivos de segurança.
     > - **Para acesso via cliente SSH externo (Terminal, PuTTY, etc.):** É **obrigatório** cadastrar a sua **SSH Public Key** aqui no Cloud-Init. Se tentar logar via SSH usando apenas senha, o servidor recusará a conexão.
     > - **Caso você não utilize chave SSH:** Você deve acessar a máquina através do **Console Web do Proxmox (noVNC)**, onde o usuário e a **Password** cadastrados funcionarão perfeitamente.
   - **Upgrade Packages**: Se você quiser atualizar os pacotes da VM quando for convertida em template, marque esta opção. Caso contrário, deixe desmarcado.
   - **IP Config**: Geralmente deixamos em `DHCP` para que a VM receba um IP novo quando clonada.
3. ⚠️ **ATENÇÃO** ⚠️: Clique no botão **Regenerate Image** (no topo) para salvar as configurações do Cloud-Init no disco virtual.
4. **Redimensionamento de Disco (Opcional)**: Se o tamanho do disco sugerido na execução do script não for suficiente, você pode aumentá-lo agora:
   - Vá na aba **Hardware** da VM.
   - Selecione o **Hard Disk (virtio0)**.
   - Clique em **Disk Action** (no menu superior) e depois em **Resize**.
   - Insira quantos Gigabytes (GB) você quer adicionar (ex: para ir de 20GB para 50GB, digite `30`). O Cloud-Init expandirá a partição automaticamente no primeiro boot!
5. **Instalação do Agent e Limpeza**: Ligue a VM e acesse-a:
   - **Via Console do Proxmox (noVNC):** Login com o usuário e a **Password** definidos no Cloud-Init (recomendado caso não utilize chave SSH).
   - **Via SSH:** Conecte usando sua chave SSH privada (`ssh usuario@ip_da_vm`).
   
   Em seguida, copie e execute o **script de limpeza** correspondente ao sistema operacional, disponível em [`cleanup-images/`](./cleanup-images/).
   
   > 💡 **Dica sobre o editor `nano`:** Se você for criar o arquivo do script de limpeza colando o texto com o `nano`, lembre-se que no **Oracle Linux e Família Red Hat (RHEL, Alma, Rocky, CentOS)** o `nano` não vem pré-instalado (apenas o `vi`). Você pode instalá-lo rapidamente com:
   > ```bash
   > sudo dnf install -y nano
   > ```
   
   Recomendamos executar o comando chamando diretamente com o interpretador e limpando o buffer de memória do shell:
   ```bash
   unset HISTFILE && history -c && sudo bash nome_do_script.sh
   ```
   *(ou dê permissão com `chmod +x nome_do_script.sh` e rode `unset HISTFILE && history -c && sudo ./nome_do_script.sh`)*

   Ele irá aguardar o Cloud-Init finalizar a rede/DNS (até 20s via `cloud-init status`), validar o DNS e instalar o `qemu-guest-agent` (abortando antes de se apagar ou desligar a VM caso o DNS ou a instalação do agente falhe), limpar os logs, resetar o `machine-id`, auto-remover o próprio script, apagar todos os históricos de comandos e **desligar a VM automaticamente** ao final.

   > ⚠️ **IMPORTANTE**: Não pule esta etapa! Executar o script de limpeza é fundamental para que os clones do template sejam gerados corretamente, sem conflitos de identidade de rede (`machine-id`) ou resíduos de histórico e arquivos temporários.
6. **Conversão**: Com a VM desligada (o script de limpeza fará isso automaticamente), clique com o botão direito na VM no Proxmox e selecione **Convert to Template**.

---

### ✏️ Como Alterar Parâmetros do Cloud-Init Após a Limpeza (DNS, Usuário, Senhas, Chaves SSH)

Se você já executou o script de limpeza e a máquina virtual já está desligada (ou até mesmo se já tiver sido convertida em Template) e precisar ajustar algum dado como **DNS Servers**, **IP**, **User**, **Password** ou **SSH Public Key**:

> 💡 **Aviso Importante:** Você **NÃO precisa ligar a máquina** e **NÃO precisa rodar o script de limpeza novamente!**

**Por que isso acontece?**
O Proxmox VE gerencia o Cloud-Init através de um drive de disco virtual independente (uma imagem ISO gerada pelo Proxmox anexada à VM). Os dados da aba Cloud-Init **não alteram o disco principal do sistema operacional (`virtio0`)** enquanto a máquina está desligada.

**Passo a passo para editar:**
1. Selecione a VM ou o Template desligado na barra lateral do Proxmox VE.
2. Vá até a aba **Cloud-Init**.
3. Dê um duplo clique no campo que deseja ajustar:
   - Exemplo (**DNS Servers**): digite os IPs separados por espaço: `10.10.10.1 10.10.10.2`.
   - Exemplo (**SSH Keys** ou **Password**): cole a nova chave ou altere a senha.
4. Clique no botão **Regenerate Image** (no menu superior da aba Cloud-Init).
5. **Pronto!** O Proxmox regravará a imagem do Cloud-Init instantaneamente. O disco do sistema operacional permanece 100% puro e sanitizado. Quando o clone for gerado e ligado, o Cloud-Init aplicará os novos parâmetros no primeiro boot.

---

## 💾 Formatos de Disco: RAW vs QCOW2 (Por que os scripts utilizam RAW?)

Durante a execução dos scripts de criação de template, o comando de importação de disco (`qm importdisk`) não força um formato arbitrário, deixando o Proxmox VE alocar o volume de acordo com as características do storage selecionado:

```bash
qm importdisk "$VM_ID" "$IMAGE_DIR/$IMAGE_NAME" "$STORAGE"
```

Em storages de bloco (LVM-Thin, ZFS, Ceph) ou quando o storage de diretório tem padrão RAW, o disco gerado será `.raw`.

### 🔍 Por que o formato RAW é a escolha padrão nos templates?

1. **Compatibilidade Universal com Qualquer Storage:**
   - No Proxmox VE, storages baseados em bloco puro (**LVM-Thin**, **ZFS** e **Ceph/RBD**) **só aceitam volumes RAW** (como volumes lógicos LVM ou zvols ZFS).
   - Se os scripts forçassem o formato `--format qcow2`, a criação do template **falharia com erro** sempre que o usuário escolhesse um storage LVM, LVM-Thin, ZFS ou Ceph.
   - Usando RAW (ou deixando o Proxmox decidir), o script funciona em 100% dos ambientes corporativos e domésticos.
2. **Desempenho Máximo de Leitura e Escrita (Near-Native I/O):**
   - O formato RAW é uma representação direta dos dados, sem overhead de processamento de metadados de alocação de clusters do QEMU.
3. **Alocação Esparsa (*Sparse File*):**
   - Mesmo em storages de arquivo/diretório, o Proxmox cria arquivos `.raw` de forma esparsa (*sparse*). Isso significa que um disco provisionado como 20GB, mas contendo apenas 2GB de dados do sistema, **ocupará fisicamente apenas 2GB no seu storage**.

### 📊 Comparativo Técnico: RAW vs QCOW2

| Característica | RAW (Raw Disk Image) | QCOW2 (QEMU Copy-On-Write) |
| :--- | :--- | :--- |
| **Desempenho (I/O)** | 🚀 **Máximo** (Near-native). Sem camada extra de metadados. | ⚡ **Muito bom**, porém com pequena sobrecarga de tradução de clusters QEMU. |
| **Compatibilidade de Storage** | 🌐 **Universal:** Suporta **LVM, LVM-Thin, ZFS, Ceph/RBD, Diretório, NFS e CIFS/Samba**. | 📁 **Apenas Storages de Arquivo:** Funciona somente em **Directory, NFS e CIFS/Samba**. Não suportado em LVM-Thin ou ZFS. |
| **Alocação de Espaço** | 💾 Arquivo esparso (*sparse file*). Ocupa apenas o tamanho real dos dados gravados. | 💾 Crescimento dinâmico sob demanda (*thin-provisioning* nativo de arquivo). |
| **Snapshots** | 📸 Gerenciados pelo storage nativo (ZFS, LVM-Thin e Ceph realizam snapshots instantâneos e atômicos). | 📸 Suporta snapshots internos encapsulados no próprio arquivo `.qcow2`. |
| **Fragmentação** | 🛡️ Sem fragmentação interna de clusters. | ⚠️ Pode sofrer fragmentação interna ao longo do tempo se houver muitas gravações/exclusões sem `discard`. |

### 🔄 Como utilizar discos em QCOW2 se desejar?

Se o seu storage for baseado em arquivos (Diretório, NFS ou CIFS) e você fizer questão de utilizar o formato QCOW2 nas suas máquinas virtuais, você tem duas opções muito simples:

#### Opção 1: Escolher QCOW2 no momento da Clonagem (Recomendado)
Ao criar uma nova máquina virtual a partir do template (clique com o botão direito no template ➔ **Clone**):
1. No campo **Mode**, selecione **Full Clone**.
2. No campo **Format**, selecione **"QEMU image format (qcow2)"**.
3. O Proxmox converterá o disco automaticamente de RAW para QCOW2 durante o clone.

#### Opção 2: Converter o disco no Proxmox a qualquer momento
Se desejar converter o disco da própria VM/Template para `.qcow2`:
1. Com a VM/Template desligado, vá na aba **Hardware**.
2. Selecione o **Hard Disk (virtio0)**.
3. No menu superior, clique em **Disk Action** ➔ **Move Storage**.
4. Selecione o storage de destino e, no campo **Format**, escolha **QEMU image format (qcow2)**.
5. Clique em **Move Disk** e o Proxmox fará a conversão transparente em poucos instantes.

---

## 📦 Estrutura dos Discos no Storage e Migração entre Nós Proxmox (Backup/Restore)

Ao visualizar o storage de discos de VM no Proxmox VE (por exemplo, na aba **VM Disks** do storage `vms-disk`), você notará que cada VM/Template possui **dois volumes criados**:

1. `base-XXXX-disk-0.raw` (ou `vm-XXXX-disk-0.raw`): Disco com tamanho definido (ex: 20 GB), contendo o sistema operacional.
2. `vm-XXXX-cloudinit.qcow2`: Disco de tamanho minúsculo (geralmente **4.00 MiB**).

---

### 🔍 O que é o disco de 4 MB (`vm-XXXX-cloudinit.qcow2`)?

Este pequeno disco de 4 MB é o **Cloud-Init Drive** (unidade virtual conectada à porta `ide2` da VM). Ele é uma mídia virtual gerada automaticamente pelo Proxmox VE contendo:
* O usuário e a senha cadastrados.
* As chaves públicas SSH autorizadas.
* As definições de rede (IP estático ou DHCP, DNS, Gateway).
* O hostname e o identificador de instância da máquina (`instance-id`).

> ⛔ **NUNCA EXCLUA ESSE DISCO DE 4 MB!**
> 
> Se você apagar o arquivo `vm-XXXX-cloudinit.qcow2` no storage:
> - A VM/Template perderá a referência de hardware do Cloud-Init (`ide2: none`).
> - Ao clonar essa máquina, o Proxmox **não conseguirá repassar os dados de rede, senhas e chaves SSH**, fazendo com que os futuros clones inicializem sem acesso remoto ou configurações de rede.

---

### 🔄 Como Funciona o Backup e a Migração de Templates para Outros Servidores Proxmox

Uma dúvida muito frequente ao gerenciar múltiplos servidores Proxmox é: *"Preciso fazer backup dos dois volumes separadamente? Ao subir em outro nó Proxmox, vou precisar recadastrar senhas e chaves SSH?"*

#### 1. O Backup é ÚNICO por Máquina Virtual (Não precisa fazer backup separado de volumes)
* No Proxmox VE, você **nunca faz backup de discos individuais**, você faz o backup da **VM completa**.
* Ao selecionar a VM Template (ex: `9000`) ➔ clicar em **Backup** ➔ **Backup now**:
  * O Proxmox gera **apenas 1 único arquivo compactado** (`vzdump-qemu-9000-....vma.zst`).
  * Esse único arquivo já empacota o disco principal de 20 GB, o disco de 4 MB do Cloud-Init e todo o arquivo de configuração de hardware e parâmetros da VM.
  * O volume de 4 MB ocupa praticamente **zero espaço adicional** no arquivo compactado.

#### 2. Os Usuários, Senhas e Chaves SSH são Preservados Automaticamente!
* As configurações da aba Cloud-Init (User, Password, SSH Keys, DNS) ficam salvas no cabeçalho de configuração da VM (`/etc/pve/qemu-server/<VMID>.conf`).
* Ao restaurar o backup em outro servidor Proxmox (via interface Web ou comando `qmrestore`):
  * O Proxmox recria a máquina com os dois volumes no lugar exato.
  * A aba **Cloud-Init** já virá **100% preenchida** com os mesmos usuários, senhas e chaves SSH configurados originalmente.

#### 3. Passo a Passo para Subir o Template em Outro Proxmox
1. **Fazer o Backup no Nó de Origem:**
   - Selecione a VM/Template ➔ **Backup** ➔ **Backup now** (armazenado em storage NFS, SMB, USB ou PBS).
2. **Restaurar no Nó de Destino:**
   - Acesse o outro Proxmox ➔ selecione o arquivo de backup ➔ clique em **Restore**.
   - Escolha o **Target Storage** do novo nó (pode ser qualquer tipo de storage: ZFS, LVM-Thin, Diretório ou Ceph). O Proxmox converte os formatos de disco automaticamente se necessário.
3. **Reconverter em Template:**
   - A VM será restaurada como uma máquina virtual comum (desligada).
   - Clique com o botão direito sobre ela e selecione **"Convert to template"**.
4. **Pronto!** O template já pode ser clonado imediatamente no novo nó, inclusive via automações com Ansible, AWX ou Terraform.

---

## 🚀 Como Criar uma VM a partir do Template (Full Clone)

Depois que o seu template estiver pronto, você nunca deve iniciá-lo diretamente. O processo correto é criar um clone desse template. Siga os passos abaixo na interface (GUI) do Proxmox:

1. Clique com o botão direito sobre o Template criado e selecione **Clone**.
2. Preencha os campos na janela que irá se abrir:
   - **VM ID**: Número de identificação da nova VM no Proxmox VE (geralmente gerado automaticamente).
   - **Name**: Hostname do servidor e nome da VM (ex: `prod-zabbix` ou `service-zabbix`).
   - **Mode**: Selecione obrigatoriamente a opção **"Full Clone"** (isso garante que o disco seja independente do template).
   - **Target Storage**: Local onde o disco da nova VM será armazenado (ex: `local-lvm` ou `local-zfs`).
   - **Format**: Formato do disco da VM. Por padrão, utilize **"QEMU image format (qcow2)"** ou deixe no padrão selecionado pelo Proxmox para o seu tipo de storage.
3. Clique em **Clone** e aguarde o processo finalizar.
4. Antes de ligar a nova VM, vá até a aba **Cloud-Init** dela e ajuste configurações como IP (se não for usar DHCP) ou senhas específicas, caso não tenha feito isso no template base.
5. Clique em **Regenerate Image** e ligue a VM!

---

## ⚠️ Notas Importantes

- A imagem baixada será armazenada no diretório `/var/lib/vz/template/iso`.
- A VM resultante será convertida em template e **não poderá ser iniciada diretamente**. Para utilizá-la, você deve criar um clone a partir deste template e então definir os parâmetros do Cloud-Init.
- 💡 **DICA DE OURO (Full Clone vs Linked Clone):** Quando for clonar o template para criar uma nova VM, escolha sempre a opção **"Full Clone"** (Clone Completo). Isso garante que a nova VM tenha seu próprio disco independente. Se você usar o *Linked Clone*, a nova VM ficará eternamente dependente do disco do template, o que pode causar problemas graves se você excluir ou alterar o template no futuro.

## 🛠️ Editando DNS após limpeza

Para ajustar o DNS de uma VM/template após rodar o script de limpeza, veja o guia completo em **[DNS_editing.md](file:///C:/Users/hugllaslima/.gemini/antigravity/brain/66cccbb7-7111-42eb-86ff-b0885f47267f/DNS_editing.md)**.

*Resumo rápido:* 
- Acesse a VM (`pct exec` ou `ssh`).
- Edite `/etc/resolv.conf` com `nano`.
- Para tornar a mudança persistente, crie `/etc/cloud/cloud.cfg.d/99-disable-resolvconf.cfg` contendo `resolv_conf: { generate: false }`.
- Re‑execute o script de limpeza, removendo a recriação automática do `resolv.conf` ou usando a flag `--skip-dns`.

> **Nota:** Caso sua rede use DHCP, configure o DNS no servidor DHCP para evitar edições manuais.