# 🧹 Scripts de Limpeza para Templates Cloud-Init

Este diretório contém scripts de limpeza desenvolvidos para preparar as máquinas virtuais antes que elas sejam convertidas em Templates no Proxmox VE.

Antes de transformar uma VM em um template, é crucial acessá-la e executar o script correspondente ao seu sistema operacional. O objetivo principal destes scripts é realizar tarefas de sanitização da imagem, tais como:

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
| `alpine_versions_clean.sh` | **Alpine Linux** | Instala via `apk`, configura o OpenRC, limpa cache/logs, auto-remove o script e desliga. |
| `debian_versions_clean.sh` | **Debian** | Usa `apt`, limpa cache, logs, reseta o `machine-id`, auto-remove o script e desliga. |
| `oracle_versions_clean.sh` | **Oracle Linux** | Usa `dnf`, limpa cache, logs, reseta o `machine-id`, auto-remove o script e desliga. |
| `rhel_versions_clean.sh` | **RHEL, AlmaLinux, Rocky Linux** e **CentOS** | Usa `dnf`, limpa cache, logs, reseta o `machine-id`, auto-remove o script e desliga. |
| `ubuntu_versions_clean.sh` | **Ubuntu** | Usa `apt`, limpa cache, logs, reseta o `machine-id`, auto-remove o script e desliga. |

## 🚀 Como Utilizar

1. Acesse a máquina virtual:
   - **Via Console do Proxmox (noVNC):** Login com o usuário e senha definidos na aba Cloud-Init.
   - **Via SSH:** Requer autenticação por **chave pública SSH** (definida previamente no Cloud-Init), pois as imagens oficiais Cloud-Init desabilitam o login SSH por senha por padrão de fábrica.
2. Copie o script correspondente para dentro da VM.
3. Torne o script executável:
   ```bash
   chmod +x nome_do_script.sh
   ```
4. Execute o script como usuário root (ou com sudo):
   ```bash
   sudo ./nome_do_script.sh
   ```
5. O script realizará toda a limpeza, **apagará a si mesmo**, limpará o histórico e a VM será desligada automaticamente ao final do processo.
6. Após a VM desligar, você pode convertê-la com segurança para **Template** no Proxmox.

## ⚠️ Avisos Importantes

- **Desligamento Automático:** Todos os scripts encerram a VM no final da execução. Certifique-se de que não há processos não salvos rodando.
- **Auto-exclusão:** O arquivo do script de limpeza se auto-remove antes de desligar, garantindo que o template final e seus futuros clones fiquem 100% limpos e sem arquivos temporários.
- **Histórico Apagado:** O histórico do shell da sua sessão será apagado. Se precisar guardar comandos, faça-o antes da execução do script.
- **Autenticação SSH por Chave (Padrão Cloud-Init):** Por padrão de segurança de todas as imagens oficiais Cloud-Init (Ubuntu, Debian, RHEL, AlmaLinux, Rocky, Oracle Linux), o login remoto por senha via SSH é desabilitado de fábrica (`PasswordAuthentication no`). Para acessar remotamente via cliente SSH (PuTTY, Terminal, etc.), é **obrigatório** ter cadastrado a **SSH Public Key** no Cloud-Init. Caso não utilize chave SSH, acesse a máquina através do **Console Web noVNC** do Proxmox utilizando o usuário e a senha definidos.
