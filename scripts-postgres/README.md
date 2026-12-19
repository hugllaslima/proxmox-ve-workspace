# 🐘 Scripts de Gerenciamento do PostgreSQL 16 e TimescaleDB

Este diretório contém scripts de automação para instalação, configuração e provisionamento de bancos de dados **PostgreSQL 16** integrado com a extensão de séries temporais **TimescaleDB** em servidores e contêineres Linux (VMs e LXC no Proxmox VE).

---

## 📜 Estrutura do Diretório

```
scripts-postgres/
├── create_db.sh
├── destroy_db.sh
├── install_pg.sh
├── manage_pg.sh
├── uninstall_pg.sh
└── README.md
```

---

## 💻 Compatibilidade de Sistemas Operacionais e Ambientes

Os scripts foram desenvolvidos e homologados especificamente para distribuições baseadas em **Ubuntu Linux** (`amd64`), devido ao provisionamento dos repositórios oficiais do PostgreSQL Global Development Group (PGDG) e do repositório APT do TimescaleDB via Packagecloud.

### 🐧 Distribuições e Versões de SO Suportadas

| Sistema Operacional | Codinome | Arquitetura | Status de Suporte | Observações |
| :--- | :--- | :--- | :--- | :--- |
| **Ubuntu Server 24.04 LTS** | `noble` | `amd64` / `x86_64` | 🟢 **Recomendado** | Versão homologada e ideal para novos deployments (Kernel 6.8+) |
| **Ubuntu Server 22.04 LTS** | `jammy` | `amd64` / `x86_64` | 🟢 **Suportado** | Totalmente testado, estável e compatível |
| **Ubuntu Server 20.04 LTS** | `focal` | `amd64` / `x86_64` | 🟡 **Compatível** | Funcional, mas recomenda-se versões mais recentes devido ao ciclo de suporte |
| **Debian GNU/Linux (11 / 12)** | `bullseye` / `bookworm` | `amd64` | 🔴 **Não Suportado Diretamente** | Incompatível sem alterações manuais (o script aponta para o repositório Ubuntu do Timescale) |
| **RHEL / Rocky / AlmaLinux** | - | `x86_64` | 🔴 **Não Suportado** | Utilizam gerenciador de pacotes `dnf`/`rpm` (os scripts utilizam `apt`) |
| **Alpine Linux** | - | `x86_64` | 🔴 **Não Suportado** | Utiliza `apk` e biblioteca `musl` (incompatível com o instalador APT) |

> [!NOTE]
> A recomendação oficial para o ambiente Proxmox VE é utilizar **Ubuntu Server 24.04 LTS** (ou 22.04 LTS) tanto em **Contêineres LXC** quanto em **Máquinas Virtuais (VMs)**.

### 🏢 Ambientes de Virtualização (Proxmox VE)

| Tipo de Ambiente | Suporte | Notas |
| :--- | :--- | :--- |
| **Contêiner LXC (Unprivileged)** | 🟢 Suportado (Recomendado) | Baixo consumo de memória e inicialização instantânea. Excelente para bancos dedicados. |
| **Contêiner LXC (Privileged)** | 🟢 Suportado | Funciona perfeitamente. |
| **Máquina Virtual (QEMU/KVM)** | 🟢 Suportado | Ideal para ambientes que necessitam de isolamento total de kernel e recursos dedicados. |

---

## 🚀 Scripts Disponíveis

### 1. `install_pg.sh` (Instalador do PostgreSQL 16 + TimescaleDB)

- **Compatibilidade**:
  - Ubuntu Server 24.04 LTS (Recomendado)
  - Ubuntu Server 22.04 LTS
  - Ubuntu Server 20.04 LTS

- **Função**:
  Realiza a instalação e configuração automatizada do **PostgreSQL 16** e do **TimescaleDB 2**, além de executar a otimização de parâmetros de performance do sistema e gerenciar o acesso de rede.

- **Onde e Quando Utilizar**:
  - **Onde**: Deve ser executado diretamente no host (VM ou contêiner LXC) dedicado a atuar como servidor de banco de dados.
  - **Quando**: No provisionamento inicial do servidor de banco de dados, antes de configurar aplicações que necessitam de armazenamento relacional ou de séries temporais (como Zabbix Server, Grafana, OnlyOffice, APIs, etc.).

- **Etapas Executadas pelo Script**:
  1. **Escolha Opcional do TimescaleDB**: Pergunta logo no início se o servidor terá suporte à extensão TimescaleDB (recomendado para Zabbix/Métricas) ou se deve instalar apenas o PostgreSQL puro.
  2. **Atualização do Sistema**: Atualiza a lista de pacotes (`apt update && apt upgrade -y`) e instala utilitários pré-requisito (`gnupg`, `postgresql-common`, `apt-transport-https`, `lsb-release`, `wget`).
  3. **Repositório Oficial PostgreSQL**: Adiciona o repositório oficial da comunidade PostgreSQL (PGDG) através do utilitário oficial `apt.postgresql.org.sh`.
  4. **Instalação dos Pacotes**: Instala o `postgresql-16` e, se solicitado, o módulo `timescaledb-2-postgresql-16`.
  5. **Definição Segura da Senha de Root (postgres)**: Solicita e confirma a senha do superusuário do banco.
  6. **Configuração de Acesso de Rede (Interativo)**:
     - Pergunta se deseja liberar acesso externo (ex: conexões remotas via pgAdmin, DBeaver ou aplicações em outros hosts).
     - Permite cadastrar faixas CIDR autorizadas (ex: `10.10.0.0/16`) no `pg_hba.conf` com criptografia `scram-sha-256`.
  7. **Tuning Automático (`timescaledb-tune`)**: Caso o TimescaleDB tenha sido selecionado, executa a ferramenta de ajuste de parâmetros de memória (`shared_buffers`, `effective_cache_size`, `work_mem`).
  8. **Habilitação de Serviço**: Reinicia o PostgreSQL para carregar as novas configurações e habilita o serviço no `systemd` para iniciar automaticamente com o sistema.

- **Como Utilizar**:
  ```bash
  # 1. Dar permissão de execução
  chmod +x install_pg.sh

  # 2. Executar como superusuário
  sudo ./install_pg.sh
  ```

> [!IMPORTANT]
> ### 🧭 Cenário Multisserviço: Quando instalar o TimescaleDB em Servidor Centralizado?
>
> Se você pretende utilizar esta VM ou Contêiner LXC como um **servidor central de banco de dados de infraestrutura** para atender simultaneamente várias ferramentas (ex: **Zabbix**, **Grafana**, **NetBox**, **SonarQube**, **RabbitMQ**, **Portainer**, etc.):
>
> 1. **Na instalação (Opção 1 do `manage_pg.sh`)**:
>    - Responda **`s` (Sim)** para instalar o suporte ao TimescaleDB.
>    - **Por quê?** Instalar o pacote no sistema operacional apenas *disponibiliza* a extensão no PostgreSQL e executa a otimização de memória (`timescaledb-tune`), que ajusta o cache de RAM do servidor de forma inteligente — beneficiando **todos os bancos** hospedados na máquina. **Isso NÃO força o uso do TimescaleDB em nenhum banco de dados.**
>
> 2. **Na criação de banco (Opção 2 do `manage_pg.sh`)**:
>    - **Para o Zabbix**: Responda **`s`** para ativar a extensão na base `zabbix` (essencial para histórico massivo de métricas e compactação).
>    - **Para NetBox, SonarQube, Grafana e outras aplicações**: Responda **`n`** para não ativar. O PostgreSQL manterá esses bancos como **100% nativos, relacionais e puros**, sem nenhuma interferência do TimescaleDB.

---

### 2. `create_db.sh` (Assistente de Criação de Banco e Usuário)

- **Compatibilidade**:
  - Ubuntu Server 24.04 LTS (Recomendado)
  - Ubuntu Server 22.04 LTS
  - Ubuntu Server 20.04 LTS
  - Distribuições Linux baseadas em Debian com PostgreSQL 16 e cliente `psql` instalados

- **Função**:
  Assistente interativo que provisiona com facilidade um novo banco de dados, usuário dedicado com senha criptografada, concede todos os privilégios necessários e opcionalmente inicializa a extensão **TimescaleDB** no banco criado.

- **Onde e Quando Utilizar**:
  - **Onde**: Deve ser executado no próprio servidor de banco de dados (onde o `install_pg.sh` já foi executado previamente).
  - **Quando**: Sempre que uma nova aplicação ou serviço precisar de um banco de dados dedicado e isolado (por exemplo, ao implantar o Zabbix Server, Grafana, n8n, microsserviços, etc.).

- **Recursos Principais**:
  - **Entrada Segura de Senha**: Utiliza o comando interativo com modo oculto (`read -s`), impedindo que a senha digitada fique visível no terminal ou gravada no histórico de comandos (`.bash_history`).
  - **Criação com Ownership Correto**: Executa `CREATE USER` e `CREATE DATABASE ... OWNER ...`, garantindo que o novo usuário seja o proprietário exclusivo do banco.
  - **Concessão Completa de Privilégios**: Aplica `GRANT ALL PRIVILEGES ON DATABASE` garantindo controle total ao usuário da aplicação.
  - **Suporte ao TimescaleDB**: Pergunta de forma interativa se a extensão TimescaleDB deve ser habilitada no novo banco (`CREATE EXTENSION IF NOT EXISTS timescaledb;`), ideal para tabelas de métricas e particionamento temporal automático.
  - **Geração de Connection String**: Identifica automaticamente o IP primário do host/contêiner via `hostname -I` e exibe a URL pronta para conexão no formato padrão:
    ```text
    postgresql://<usuario>:<senha>@<ip-servidor>:5432/<nome-banco>
    ```

- **Como Utilizar**:
  ```bash
  # 1. Dar permissão de execução
  chmod +x create_db.sh

  # 2. Executar como superusuário
  sudo ./create_db.sh
  ```

---

### 3. `destroy_db.sh` (Assistente de Exclusão Segura de Banco e Usuário)

- **Compatibilidade**:
  - Ubuntu Server 24.04 LTS / 22.04 LTS / 20.04 LTS
  - Debian 11 / 12 e derivados com PostgreSQL instalado

- **Função**:
  Permite excluir de forma assistida e segura um banco de dados específico, listando as bases existentes, desconectando sessões ativas e opcionalmente removendo o usuário proprietário associado.

- **Recursos Principais**:
  - **Listagem Automática**: Exibe todos os bancos do servidor (exceto templates/sistema) com nome, dono e tamanho ocupado em disco.
  - **Proteção de Bancos de Sistema**: Impede a remoção acidental de `postgres`, `template0` e `template1`.
  - **Backup Preventivo**: Pergunta se o administrador deseja realizar um dump (`pg_dump | gzip`) antes de apagar a base.
  - **Encerramento Forçado de Conexões**: Encerra processos ativos conectados ao banco para evitar falhas de lock durante o `DROP DATABASE`.
  - **Exclusão de Usuário com Salvaguarda**: Oferece remover o usuário/role proprietário, verificando antes se ele é dono de outras bases no servidor.

- **Como Utilizar**:
  ```bash
  # 1. Dar permissão de execução
  chmod +x destroy_db.sh

  # 2. Executar como superusuário ou usuário postgres
  sudo ./destroy_db.sh
  ```

---

### 4. `uninstall_pg.sh` (Desinstalador Completo do PostgreSQL + TimescaleDB)

- **Compatibilidade**:
  - Ubuntu Server 24.04 LTS
  - Ubuntu Server 22.04 LTS
  - Ubuntu Server 20.04 LTS
  - Distribuições Debian/Ubuntu em Contêineres LXC e Máquinas Virtuais (VMs)

- **Função**:
  Realiza a desinstalação segura e completa do **PostgreSQL** e **TimescaleDB**, eliminando serviços, pacotes, diretórios de dados, configurações, repositórios de terceiros e usuários de sistema criados.

- **Onde e Quando Utilizar**:
  - **Onde**: Diretamente na VM ou Contêiner LXC onde o PostgreSQL está instalado.
  - **Quando**: Para resetar um ambiente de testes, desativar um nó de banco de dados ou reinstalar o serviço do zero sem deixar resíduos de configurações antigas.

- **Recursos e Medidas de Segurança**:
  - **Confirmação Obrigatória**: Exige digitação explícita de `CONFIRMAR` para evitar execuções acidentais em produção.
  - **Backup Opcional de Resgate**: Oferece a geração automática de um dump completo (`pg_dumpall | gzip`) salvo em `/root/backups_postgres/` antes da remoção dos dados.
  - **Encerramento de Processos**: Finaliza processos em execução e clusters ativos antes do descarte.
  - **Purga de Pacotes e Repositórios**: Remove pacotes (`apt purge`), repositórios PGDG/TimescaleDB e chaves GPG adicionadas.
  - **Limpeza de Diretórios e Usuário**: Exclui os diretórios `/var/lib/postgresql`, `/etc/postgresql*` e remove o usuário de sistema `postgres`.

- **Como Utilizar**:
  ```bash
  # 1. Dar permissão de execução
  chmod +x uninstall_pg.sh

  # 2. Executar como superusuário
  sudo ./uninstall_pg.sh
  ```

---

### 5. `manage_pg.sh` (Painel All-in-One — Script Principal Recomendado)

> [!IMPORTANT]
> **Este é o script principal e recomendado para uso.** Ele é 100% autônomo e contém toda a lógica interna integrada. Não depende dos demais scripts do diretório para funcionar.

- **Compatibilidade**:
  - Ubuntu Server 24.04 LTS / 22.04 LTS / 20.04 LTS
  - Contêineres LXC e Máquinas Virtuais (VMs)

- **Função**:
  Painel de controle interativo e **completamente autossuficiente** que centraliza todas as operações de gerenciamento do PostgreSQL em um único arquivo. Toda a lógica de instalação, criação, exclusão, redes, usuários, permissões e desinstalação está **embutida internamente**, sem chamadas a scripts externos.

- **Como Utilizar**:
  ```bash
  # 1. Dar permissão de execução
  chmod +x manage_pg.sh

  # 2. Executar como superusuário
  sudo ./manage_pg.sh
  ```

---

#### 📋 Menu Integrado do `manage_pg.sh`

| Opção | Módulo | Descrição Resumida |
| :---: | :--- | :--- |
| **1** | Instalar PostgreSQL 16 | Instala PG16 + TimescaleDB opcional, define senha do superusuário e libera redes autorizadas |
| **2** | Criar Banco de Dados e Usuário | Provisiona banco (`UTF8` / `template0`), revoga `CONNECT` de `PUBLIC`, cria usuário owner e ativa TimescaleDB opcional |
| **3** | Gerenciar Redes e Acessos Externos | Submenu: listar / adicionar / remover regras CIDR no `pg_hba.conf` sem downtime |
| **4** | Excluir Banco de Dados | Lista, confirma e remove banco com backup preventivo e encerramento de sessões |
| **5** | Status do Serviço e Conexões Ativas | Status `systemd` + sessões em tempo real via `pg_stat_activity` |
| **6** | Desinstalar PostgreSQL | Limpeza profunda: purge, dados, repositórios, usuário de sistema |
| **7** | **Gerenciar Usuários e Permissões** | **Submenu completo de gestão de roles, permissões e senhas** |
| **8** | **Listar Bancos de Dados** | **Exibe os bancos existentes com dono, tamanho, encoding, TimescaleDB e conexões ativas** |
| **0** | Sair | Encerra o painel |

---

#### 👤 Módulo 7 — Gerenciamento de Usuários e Permissões (detalhado)

Este módulo é acessado pela **Opção 7** do menu principal e centraliza toda a gestão de roles PostgreSQL. É composto por 6 sub-funções:

---

##### 7.1 — Listar Usuários e Permissões

Exibe uma listagem detalhada de todos os usuários (roles) cadastrados no servidor PostgreSQL, excluindo os roles internos do sistema (prefixo `pg_`). Para cada usuário são exibidos:

| Atributo | Descrição |
| :--- | :--- |
| **SuperUsuário** | `SIM` se possui privilégios totais (`SUPERUSER`) |
| **Criar DB** | `SIM` se pode criar novos bancos de dados (`CREATEDB`) |
| **Criar Role** | `SIM` se pode criar novos roles/usuários (`CREATEROLE`) |
| **Pode Login** | `SIM` se está habilitado para conexão (`LOGIN`) |
| **Replicação** | `SIM` se pode ser usado em streaming replica (`REPLICATION`) |
| **Bancos c/ acesso** | Lista de bancos onde o usuário possui permissão de `CONNECT` |

**Consulta interna utilizada**: `pg_roles` + `has_database_privilege()`

---

##### 7.2 — Criar Novo Usuário

Cria um novo role PostgreSQL com senha segura (digitação oculta com confirmação) e permite selecionar um dos 4 **perfis de permissão pré-definidos**:

| Perfil | Opção | Flags criadas | Indicado para |
| :--- | :---: | :--- | :--- |
| **Padrão** | 1 | `LOGIN` | Usuários de aplicação (recomendado para apps) |
| **Criador de BD** | 2 | `LOGIN CREATEDB` | DBAs que precisam criar bancos |
| **Superusuário** | 3 | `LOGIN SUPERUSER` | Administração total (use com cautela!) |
| **Replicação** | 4 | `LOGIN REPLICATION NOSUPER` | Streaming replica / standby |

Após a criação, é oferecida a opção de **vincular o usuário a um banco existente** (concedendo `CONNECT` no banco e `USAGE` no schema `public`).

---

##### 7.3 — Ajustar Permissões de Usuário em Banco

Permite configurar ou revogar permissões granulares de um usuário em um banco de dados específico. Exibe listas de usuários e bancos disponíveis para seleção interativa, com 5 modos de operação:

| Opção | Nível | O que é aplicado |
| :---: | :--- | :--- |
| **1** | ALL PRIVILEGES | `GRANT ALL` no banco, todas as tabelas, sequências, funções e `DEFAULT PRIVILEGES` |
| **2** | Somente Leitura | `GRANT CONNECT` + `GRANT SELECT` em tabelas e sequências + `DEFAULT PRIVILEGES SELECT` |
| **3** | Leitura + Escrita | `GRANT CONNECT` + `GRANT SELECT, INSERT, UPDATE, DELETE` em tabelas + `DEFAULT PRIVILEGES` |
| **4** | Tornar Dono do Banco | `ALTER DATABASE ... OWNER TO ...` |
| **5** | Revogar Tudo | `REVOKE ALL` em tabelas, sequências, funções, schema e banco |

> [!TIP]
> As opções **1, 2 e 3** também aplicam `ALTER DEFAULT PRIVILEGES`, garantindo que **futuras tabelas criadas** no banco já sejam acessíveis ao usuário, sem precisar rodar `GRANT` novamente.

---

##### 7.4 — Alterar Senha de Usuário

Altera a senha de qualquer usuário existente com autenticação dupla (nova senha + confirmação). Lista apenas usuários com `rolcanlogin = true` para facilitar a seleção.

**Comando interno**: `ALTER USER "<usuario>" WITH PASSWORD '<nova_senha>';`

---

##### 7.5 — Excluir Usuário

Remove um role PostgreSQL com verificação de segurança em múltiplas camadas:

1. **Proteção do superusuário `postgres`**: O usuário interno nunca pode ser excluído pelo script.
2. **Detecção de bancos proprietários**: Verifica se o usuário é `OWNER` de algum banco de dados.
3. **Resolução automática de dependências**: Caso existam dependências, oferece executar:
   ```sql
   REASSIGN OWNED BY "<usuario>" TO postgres;
   DROP OWNED BY "<usuario>";
   ```
   Antes de prosseguir com o `DROP USER`.
4. **Confirmação final**: Exige confirmação explícita (`s/n`) antes da exclusão.

---

##### 7.6 — Isolar Bancos Existentes (Revogar PUBLIC)

Revoga a permissão padrão `CONNECT` da role `PUBLIC` em todos os bancos de aplicação existentes no servidor (excluindo `template0`, `template1` e `postgres`), mantendo o acesso restrito apenas ao dono (`OWNER`) de cada banco e aos superusuários.

**Comandos aplicados por banco**:
```sql
REVOKE CONNECT ON DATABASE "<banco>" FROM PUBLIC;
GRANT CONNECT ON DATABASE "<banco>" TO "<dono>";
```

---

## 💡 Fluxo de Trabalho Recomendado no Proxmox VE

Um cenário típico de uso dentro do Proxmox VE é provisionar um contêiner LXC leve para centralizar bancos de dados. O ponto de entrada único é o **`manage_pg.sh`**:

```mermaid
flowchart LR
    A["Host Proxmox VE"] --> B["Criar CT LXC (Ubuntu 24.04)"]
    B --> C["Copiar manage_pg.sh"]
    C --> D["Opção 1: Instalar PostgreSQL"]
    D --> E["Opção 2: Criar banco\n(ex: banco 'zabbix')"]
    E --> F["Opção 7: Gerenciar\nUsuários e Permissões"]
    F --> G["Serviços Conectados\n(Zabbix Server / pgAdmin)"]
```

1. **Provisione um Contêiner LXC ou VM**:
   - Utilize um template Ubuntu Server (22.04 ou 24.04).
   - Defina os recursos (ex: 2 a 4 vCPUs, 2 a 8 GB RAM dependendo da carga).
2. **Transfira apenas o `manage_pg.sh`**:
   - Copie somente este arquivo para o servidor — ele é completamente autossuficiente.
   - Dê permissão de execução: `chmod +x manage_pg.sh`
3. **Execute e use o menu interativo**:
   - `sudo ./manage_pg.sh`
   - **Opção 1**: Instale o PostgreSQL (com ou sem TimescaleDB).
   - **Opção 2**: Crie bancos para cada aplicação (ex: Zabbix, NetBox, SonarQube, Grafana).
   - **Para o Zabbix**: Confirme a ativação da extensão TimescaleDB (`s`).
   - **Para NetBox, SonarQube, Grafana, etc.**: Responda não (`n`) para manter o banco relacional 100% puro.
   - **Opção 7**: Gerencie usuários e ajuste permissões conforme necessário.
4. **Conecte sua Aplicação**:
   - Utilize a string de conexão exibida no final de cada criação nas configurações do seu serviço.

---

## 🔒 Boas Práticas e Segurança

- **Princípio do menor privilégio**: Ao criar usuários para aplicações, utilize o **Perfil Padrão** (somente `LOGIN`) e ajuste as permissões com a **Opção 7.3** conforme o nível de acesso necessário. Evite conceder `SUPERUSER` a usuários de aplicação.
- **Revisão periódica de permissões**: Use a **Opção 7.1** regularmente para auditar quais usuários existem e quais bancos eles podem acessar.
- **Controle de Firewall**: Se você liberou acesso externo durante a instalação, restrinja o acesso à porta `5432` no Firewall do Proxmox VE ou via `ufw` apenas para os IPs dos clientes autorizados:
  ```bash
  sudo ufw allow from <IP_DO_CLIENTE> to any port 5432 proto tcp
  ```
- **Autenticação SCRAM-SHA-256**: O script configura o método moderno e seguro de senhas `scram-sha-256` no `pg_hba.conf`, prevenindo ataques de interceptação de credenciais.
- **Backups**: Recomenda-se configurar agendamentos periódicos de backup no Proxmox VE (`vzdump` para o container LXC/VM) ou rotinas com `pg_dump` para proteção lógica dos dados.
- **Senhas de usuários**: A digitação de senhas é sempre feita em modo oculto (`read -s`) para evitar exposição no terminal e no histórico do shell (`.bash_history`).
