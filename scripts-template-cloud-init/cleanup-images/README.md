# 🧹 Scripts de Limpeza para Templates Cloud-Init

Este diretório contém scripts de limpeza desenvolvidos para preparar as máquinas virtuais antes que elas sejam convertidas em Templates no Proxmox VE.

Antes de transformar uma VM em um template, é crucial acessá-la e executar o script correspondente ao seu sistema operacional. O objetivo principal destes scripts é realizar tarefas de sanitização da imagem, tais como:

- ⏳ **Espera Automática pelo Cloud-Init (com limite de 20s):** Verifica `cloud-init status` no início da execução por até 20 segundos para aguardar a rede e o DNS no 1º boot sem travar indefinidamente caso o Cloud-Init esteja atualizando pacotes em segundo plano.
- 🛡️ **Validação de DNS e Proteção Contra Falha do `qemu-guest-agent`:** Caso o `qemu-guest-agent` ainda não esteja instalado, testa a resolução de DNS (com 3 tentativas) e confirma se o pacote foi realmente instalado. Se houver falha de DNS ou instalação, o script **interrompe a execução sem apagar a si mesmo e sem desligar a VM**, permitindo corrigir e reexecutar facilmente.
- 📦 Instalação do `qemu-guest-agent` para melhor integração com o Proxmox.
- 🗑️ Limpeza de logs do sistema e do Cloud-Init.
- 🕒 Limpeza do histórico de comandos aplicados (`bash_history` e etc).
- 🔄 Reset do `machine-id` para garantir que os clones recebam um novo IP via DHCP de forma correta.
- 🧹 **Auto-remoção do próprio script de limpeza**, garantindo que nenhum arquivo residual permaneça na imagem base.
- ✨ Outras remoções necessárias para garantir que o template seja uma imagem base limpa e pronta para clonagem.

## 🎯 Scripts e Distribuições Suportadas

Utilize o script adequado de acordo com a imagem do sistema operacional da sua máquina virtual:

| Script | Sistema Operacional | Descrição |
| :--- | :--- | :--- |
| `alpine_versions_clean.sh` | **Alpine Linux** | Usa `sh` + `apk` (suporta `root`, `doas` ou `sudo`), instala `qemu-guest-agent`, `sudo` e `openssh-server-pam` (`UsePAM yes`), limpa cache/logs, auto-remove o script e desliga. |
| `debian_versions_clean.sh` | **Debian** | Usa `apt` (com suporte automático a `archive.debian.org` para Debian 10 Buster e Debian 11 Bullseye arquivados/EOL), corrige o timeout de rede no boot, limpa cache/logs, reseta o `machine-id`, auto-remove o script e desliga. |
| `oracle_versions_clean.sh` | **Oracle Linux** | Usa `dnf`, limpa cache, logs, reseta o `machine-id`, auto-remove o script e desliga. |
| `rhel_versions_clean.sh` | **RHEL, AlmaLinux, Rocky Linux** e **CentOS** | Usa `dnf`, limpa cache, logs, reseta o `machine-id`, auto-remove o script e desliga. |
| `ubuntu_versions_clean.sh` | **Ubuntu** | Usa `apt`, limpa cache, logs, reseta o `machine-id`, auto-remove o script e desliga. |

## 🚀 Como Utilizar

1. Acesse a máquina virtual:
   - **Via Console do Proxmox (noVNC):** Login com o usuário e senha definidos na aba Cloud-Init.
   - **Via SSH:** Requer autenticação por **chave pública SSH** (definida previamente no Cloud-Init), pois as imagens oficiais Cloud-Init desabilitam o login SSH por senha por padrão de fábrica.
2. Copie o script correspondente para dentro da VM.
   > 💡 **Dica sobre o editor de texto (`nano`):**  
   > Caso você prefira criar o arquivo dentro da VM colando o código com o editor `nano`:
   > - Em distribuições **Oracle Linux e Família Red Hat** (Oracle Linux 8/9, RHEL 8/9, AlmaLinux, Rocky Linux, CentOS), o `nano` não vem pré-instalado de fábrica (apenas o `vi`). Instale-o facilmente antes com:
   >   ```bash
   >   sudo dnf install -y nano
   >   ```
   > - No **Alpine Linux**: `sudo apk add nano` (caso queira usar o nano no lugar do vi).
   > - No **Debian e Ubuntu**: O editor `nano` já vem pré-instalado por padrão.
3. Execute o script desativando a gravação de histórico da sessão atual:
   ```bash
   unset HISTFILE && history -c && sudo bash nome_do_script.sh
   ```
   *(Caso prefira executar como binário: `chmod +x nome_do_script.sh && unset HISTFILE && history -c && sudo ./nome_do_script.sh`)*

   > 💡 **Por que executar com `sudo bash` e `unset HISTFILE && history -c`?**
   > - Executar diretamente com `sudo bash` dispensa a necessidade de rodar `chmod +x`.
   > - O comando `unset HISTFILE && history -c` esvazia a memória RAM do terminal atual e instrui o shell a não gravar nada no arquivo `~/.bash_history` ao encerrar a sessão durante o desligamento.
4. O script realizará toda a limpeza de pacotes e logs, **apagará a si mesmo**, removerá todos os arquivos de histórico do sistema e a VM será desligada automaticamente.
5. Após a VM desligar, você pode convertê-la com segurança para **Template** no Proxmox.

## ⚠️ Avisos Importantes

- **Desligamento Automático (somente em caso de sucesso):** Todos os scripts encerram a VM no final da execução com `sync` prévio. Caso a validação de DNS ou a instalação do `qemu-guest-agent` falhe, a execução é **abortada com erro** antes de remover o script e antes de desligar a VM, evitando gerar templates sem o agente instalado.
- **Espera pelo Cloud-Init no 1º Boot:** No início da execução, os scripts consultam `sudo cloud-init status` (com limite máximo de 20 segundos) para aguardar que a rede (`netplan`/`systemd-resolved`/DHCP) e o DNS terminem de subir antes do `apt`/`dnf`/`apk`, sem bloquear por minutos caso a opção *Upgrade packages* esteja ativa em segundo plano.
- **Auto-exclusão:** O arquivo do script de limpeza se auto-remove antes de desligar (apenas quando a instalação do agente e a limpeza são concluídas com sucesso), garantindo que o template final e seus futuros clones fiquem 100% limpos e sem arquivos temporários residuais.
- **Histórico 100% Limpo (`unset HISTFILE && history -c`):** O Bash armazena os comandos digitados na memória RAM durante a sessão interativa. Quando a máquina é desligada (`poweroff`), o encerramento do shell grava automaticamente a memória RAM no arquivo `~/.bash_history`. Ao executar o script com `unset HISTFILE && history -c`, você esvazia o buffer da sessão e desativa a gravação no logout, garantindo que a VM clonada inicie com o `history` completamente zerado.
- **Autenticação SSH por Chave (Padrão Cloud-Init):** Por padrão de segurança de todas as imagens oficiais Cloud-Init (Ubuntu, Debian, RHEL, AlmaLinux, Rocky, Oracle Linux), o login remoto por senha via SSH é desabilitado de fábrica (`PasswordAuthentication no`). Para acessar remotamente via cliente SSH (PuTTY, Terminal, etc.), é **obrigatório** ter cadastrado a **SSH Public Key** no Cloud-Init. Caso não utilize chave SSH, acesse a máquina através do **Console Web noVNC** do Proxmox utilizando o usuário e a senha definidos.
- **Alterações no Cloud-Init pós-limpeza (Sem religar a VM):** Se após rodar o script de limpeza você precisar alterar dados do Cloud-Init (como DNS Servers, IP, senhas ou chaves SSH), **não é necessário ligar a máquina nem rodar a limpeza novamente**. Basta alterar o campo desejado na aba Cloud-Init no Proxmox e clicar em **Regenerate Image**. O Proxmox atualiza apenas o drive virtual do Cloud-Init sem tocar no disco do sistema operacional, mantendo a limpeza 100% intacta.
- **Particularidade Crítica do Alpine Linux (`nocloud_alpine` + SSH / Termius / Ansible):**
  1. A imagem oficial do Alpine **não traz `sudo` nem `bash` pré-instalados** (usa `sh`/`ash` e `doas`/`root`).
  2. O OpenSSH padrão do Alpine é compilado **sem PAM** e trata contas com `!` no `/etc/shadow` (criadas sem senha ou travadas pelo Cloud-Init) como bloqueadas até para chave SSH — podendo fechar a sessão SSH/Termius com erro `end of file` se faltarem chaves do host (`ssh-keygen -A`) ou se a conta estiver com `!`.
  3. **Procedimento obrigatório antes de acessar via SSH/Termius no 1º boot:**
     - Acesse pelo **Console do Proxmox (`xterm.js` ou `noVNC`)**, vire root (`doas sh` ou `su -`) e execute:
       ```sh
       ssh-keygen -A
       sed -i 's/^<usuario>:!:/<usuario>:*:/' /etc/shadow
       rc-service sshd restart
       apk add sudo
       ```
       *(Substitua `<usuario>` pelo usuário configurado no Cloud-Init, ex.: `ansible` ou `alpine`.)*
  4. Em seguida, execute a limpeza com `sh` (não `bash`, e sem `history -c`, pois o `ash` do Alpine não aceita `-c`): `unset HISTFILE && sudo sh alpine_versions_clean.sh` (ou sem `sudo` se já estiver como `root`). O próprio `alpine_versions_clean.sh` já instala `sudo` e `openssh-server-pam` com `UsePAM yes` e `PasswordAuthentication no`, garantindo que futuros clones funcionem via chave SSH e Ansible/AWX sem bloqueios.
