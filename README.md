# Cluster Kubernetes na AWS com Terraform e Ansible

![Terraform](https://img.shields.io/badge/Terraform-1.12-844FBA?logo=terraform&logoColor=white)
![Ansible](https://img.shields.io/badge/Ansible-2.17-EE0000?logo=ansible&logoColor=white)
![Kubernetes](https://img.shields.io/badge/Kubernetes-kubeadm-326CE5?logo=kubernetes&logoColor=white)
![AWS](https://img.shields.io/badge/AWS-EC2-FF9900)
![Ubuntu](https://img.shields.io/badge/Ubuntu-24.04-E95420?logo=ubuntu&logoColor=white)

Provisionamento de um cluster Kubernetes com **kubeadm** na **AWS**, usando **Terraform** para criar a infraestrutura (IaC) e **Ansible** para configurar os servidores. O objetivo final é publicar uma aplicação no cluster.

> [!ALERTA]
> Os recursos criados **geram cobrança** na sua conta AWS. Ao terminar os testes, [destrua o ambiente](#destruindo-o-ambiente).

## Índice

- [Arquitetura](#arquitetura)
- [Tecnologias](#tecnologias)
- [Pré-requisitos](#pré-requisitos)
- [Etapa 1: Infraestrutura com Terraform](#etapa-1-infraestrutura-com-terraform)
- [Etapa 2: Configuração com Ansible](#etapa-2-configuração-com-ansible)
- [Verificando o cluster](#verificando-o-cluster)
- [Solução de problemas](#solução-de-problemas)
- [Destruindo o ambiente](#destruindo-o-ambiente)
- [Próximos passos](#próximos-passos)
- [Referências](#referências)

## Arquitetura

```mermaid
flowchart LR
    U["Sua máquina<br/>Terraform + Ansible"]
    subgraph AWS["AWS (us-east-1)"]
        CP["Control Plane<br/>t3.medium"]
        W1["Worker 1<br/>t3.medium"]
        W2["Worker 2<br/>t3.medium"]
        CP --- W1
        CP --- W2
    end
    U -- "Terraform (API da AWS)" --> AWS
    U -- "Ansible (SSH)" --> CP
    U -- "Ansible (SSH)" --> W1
    U -- "Ansible (SSH)" --> W2
```

| Item | Valor |
|---|---|
| Instâncias | 3 x EC2 `t3.medium` (1 control plane e 2 workers) |
| Região | `us-east-1` |
| Sistema operacional | Ubuntu 24.04 |
| AMI | `ami-0b6c6ebed2801a5cb` |
| Chave SSH | `ubuntu-ssh-key` |

## Tecnologias

| Ferramenta | Função |
|---|---|
| Terraform | Provisionamento da infraestrutura |
| Ansible | Configuração dos servidores |
| kubeadm | Criação do cluster Kubernetes |
| containerd | Runtime de containers |
| Calico | Rede dos pods (CNI) |

## Pré-requisitos

### Ambiente local

- Ubuntu 26.04 LTS (nativo ou via WSL)
- [Terraform](https://developer.hashicorp.com/terraform/install) 1.17
- [Ansible](https://docs.ansible.com/projects/ansible/latest/installation_guide/installation_distros.html) (`ansible-core`) 2.21.5
- Python 3.14 (exigido pelo `ansible-core` 2.21)
- [AWS CLI](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html)
- Git

Confira as versões instaladas:

```bash
terraform version
ansible --version
python3 --version
aws --version
```

### Conta AWS

- Usuário IAM com [acesso programático](https://docs.aws.amazon.com/cli/latest/userguide/cli-authentication-user.html) e permissão para criar os recursos do projeto
- Par de chaves SSH chamado `ubuntu-ssh-key` na região `us-east-1` (veja como criar no [passo 2](#2-crie-a-chave-ssh))

## Etapa 1: Infraestrutura com Terraform

### 1. Autentique o AWS CLI

Escolha **uma** das opções.

**Opção 1: configuração interativa**

```bash
aws configure
```

**Opção 2: variáveis de ambiente** (valem apenas para o terminal atual)

```bash
export AWS_ACCESS_KEY_ID="SUA_ACCESS_KEY_ID"
export AWS_SECRET_ACCESS_KEY="SUA_SECRET_ACCESS_KEY"
export AWS_DEFAULT_REGION="us-east-1"
```

Valide a autenticação:

```bash
aws sts get-caller-identity
```

> [!ALERTA]
> Nunca envie para o repositório suas credenciais, o arquivo `.pem` ou os arquivos de estado do Terraform (`*.tfstate`).

### 2. Crie a chave SSH

Pule este passo se a chave já existir na AWS **e** você tiver o arquivo `.pem`.

```bash
mkdir -p ~/.ssh
aws ec2 create-key-pair \
  --region us-east-1 \
  --key-name ubuntu-ssh-key \
  --query 'KeyMaterial' \
  --output text > ~/.ssh/ubuntu-ssh-key.pem
chmod 400 ~/.ssh/ubuntu-ssh-key.pem
```

> [!ATENÇÃO]
> Se usar outro nome para a chave, atualize-o nas configurações do Terraform **e** do Ansible.

### 3. Confira a AMI (opcional)

IDs de AMI variam por região, e novas imagens são publicadas com o tempo. Para consultar a imagem mais recente do Ubuntu 24.04:

```bash
aws ssm get-parameters \
  --region us-east-1 \
  --names /aws/service/canonical/ubuntu/server/24.04/stable/current/amd64/hvm/ebs-gp3/ami-id \
  --query 'Parameters[0].Value' \
  --output text
```

### 4. Provisione a infraestrutura

Clone o projeto:

```bash
git clone https://github.com/gacvieira/terraform-deploy-to-aws.git
cd terraform-deploy-to-aws
```

Arquivos do Terraform:

| Arquivo | Descrição |
|---|---|
| `provider.tf` | Configuração do provider |
| `compute.tf` | Servidores (EC2) |
| `security.tf` | Security Group |
| `variables.tf` | Declaração das variáveis |
| `terraform.tfvars` | Valores das variáveis |
| `output.tf` | Definição dos outputs |

No diretório que contém os arquivos `.tf`, execute:

```bash
terraform init       # baixa os providers
terraform fmt        # formata os arquivos .tf
terraform validate   # valida a configuração
terraform plan       # mostra o que será criado
terraform apply      # cria os recursos (confirme com "yes")
```

### 5. Verifique as instâncias

```bash
aws ec2 describe-instances \
  --region us-east-1 \
  --filters "Name=instance-state-name,Values=running" \
  --query 'Reservations[].Instances[].[InstanceId,InstanceType,PublicIpAddress,PrivateIpAddress]' \
  --output table
```

Para acessar um servidor:

```bash
ssh -i ~/.ssh/ubuntu-ssh-key.pem ubuntu@<IP_PUBLICO>
```

## Etapa 2: Configuração com Ansible

Com a infraestrutura criada, o Ansible instala os requisitos nas instâncias e monta o cluster com kubeadm. A estrutura das roles foi gerada com `ansible-galaxy`, e os principais módulos usados são `apt`, `deb822_repository`, `dpkg_selections`, `replace`, `shell`, `command`, `file`, `blockinfile`, `debug` e `add_host`.

### Estrutura de pastas

```text
ansible/install-k8s/
├── .ansible.cfg
├── hosts.ini
├── main.yml
└── roles/
    ├── install-k8s/
    │   └── tasks/
    │       ├── main.yml
    │       └── install.yml
    ├── create-cluster/
    │   └── tasks/
    │       ├── main.yml
    │       └── init-cluster.yml
    └── join-workers/
        └── tasks/
            ├── main.yml
            └── join-cluster.yml
```

Cada role também contém as pastas padrão do `ansible-galaxy` (`defaults`, `handlers`, `meta`, `tests` e `vars`) e um `README.md`.

### 1. Preencha o inventário (`hosts.ini`)

Use os IPs exibidos pelo `terraform apply` ou pelo `aws ec2 describe-instances`. Escolha uma instância para ser o control plane e as outras duas para serem workers:

```ini
[k8s-master]
<IP_PUBLICO_MASTER>

[k8s-workers]
<IP_PUBLICO_WORKER_1>
<IP_PUBLICO_WORKER_2>

[k8s-workers:vars]
K8S_MASTER_NODE_IP=<IP_PRIVADO_MASTER>
K8S_API_SECURE_PORT=6443
```

> [!NOTE]
> Os hosts usam o IP **público**, e `K8S_MASTER_NODE_IP` usa o IP **privado** do control plane.

### 2. Carregue a chave SSH

```bash
eval "$(ssh-agent -s)"
ssh-add ~/.ssh/ubuntu-ssh-key.pem
```

### 3. Execute o playbook

A partir da raiz do repositório:

```bash
cd ansible/install-k8s/
ANSIBLE_CONFIG=.ansible.cfg ansible-playbook -i hosts.ini main.yml
```

### O que o playbook faz

As roles são executadas nesta ordem:

| Ordem | Role | Hosts |
|---|---|---|
| 1 | `install-k8s` | todos |
| 2 | `create-cluster` | control plane |
| 3 | `join-workers` | workers |

**`install-k8s`**

- Desativa o swap e o remove do `/etc/fstab`
- Configura os módulos do kernel para carregar no boot e os carrega
- Ajusta os parâmetros `sysctl` e os aplica sem reiniciar
- Instala o containerd, gera sua configuração em `/etc/containerd` e habilita o cgroup do systemd
- Adiciona o repositório do Kubernetes
- Instala `kubeadm`, `kubelet` e `kubectl` e fixa suas versões

**`create-cluster`**

- Remove um cluster anterior, caso exista
- Inicializa o cluster
- Cria o diretório `.kube` e vincula o `admin.conf` a `~/.kube/config`
- Instala a rede de pods Calico
- Gera o token e o hash da CA para os workers
- Guarda o token e o hash em um host temporário (`add_host`)

**`join-workers`**

- Remove uma configuração anterior de cluster, caso exista
- Adiciona os workers ao cluster

> [!CUIDADO]
> O playbook remove o cluster existente antes de criar outro. Não o execute novamente em um cluster com cargas que você queira preservar.

## Verificando o cluster

Acesse o control plane:

```bash
ssh -i ~/.ssh/ubuntu-ssh-key.pem ubuntu@<IP_PUBLICO_MASTER>
```

Depois, execute:

```bash
sudo systemctl status kubelet   # serviço do kubelet
kubectl get nodes               # os 3 nós devem aparecer como Ready
kubectl get pods -A -o wide     # pods de todos os namespaces
```

> [!DICA]
> Se o `kubectl` não encontrar o cluster, use `sudo kubectl --kubeconfig /etc/kubernetes/admin.conf get nodes`.

## Solução de problemas

| Sintoma | O que verificar |
|---|---|
| `Permission denied (publickey)` | Se a chave foi carregada (`ssh-add -l`). Tente adicionar `-u ubuntu` ao comando `ansible-playbook` |
| Timeout na conexão SSH | O IP público atual e a porta 22 no Security Group |
| Workers não entram no cluster | O `K8S_MASTER_NODE_IP` e a porta 6443 no Security Group |
| Nós em `NotReady` | Os pods do Calico (`kubectl get pods -A`) |

## Destruindo o ambiente

Volte à raiz do repositório, onde estão os arquivos `.tf`, e execute:

```bash
terraform destroy -auto-approve
```

Se você criou a chave SSH apenas para este projeto, remova-a também:

```bash
aws ec2 delete-key-pair --region us-east-1 --key-name ubuntu-ssh-key
rm -f ~/.ssh/ubuntu-ssh-key.pem
```

## Próximos passos

- [x] Provisionar a infraestrutura com Terraform
- [x] Criar o cluster com Ansible e kubeadm
- [ ] Publicar uma aplicação no cluster

## Referências

- [Instalação do Terraform](https://developer.hashicorp.com/terraform/install)
- [Instalação do Ansible](https://docs.ansible.com/projects/ansible/latest/installation_guide/installation_distros.html)
- [Instalação do AWS CLI](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html)
- [Autenticação com usuário IAM](https://docs.aws.amazon.com/cli/latest/userguide/cli-authentication-user.html)
- [Variáveis de ambiente do AWS CLI](https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-envvars.html)
- [Instalação do kubeadm](https://kubernetes.io/docs/setup/production-environment/tools/kubeadm/install-kubeadm/)
- [Criação de um cluster com kubeadm](https://kubernetes.io/docs/setup/production-environment/tools/kubeadm/create-cluster-kubeadm/)
- [containerd como runtime](https://kubernetes.io/docs/setup/production-environment/container-runtimes/#containerd)
- [Instalação do Calico](https://docs.tigera.io/calico/latest/getting-started/kubernetes/self-managed-onprem/onpremises#install-calico-with-kubernetes-api-datastore-50-nodes-or-less)

## Conexão

- **GitHub:** [@gacvieira](https://github.com/gacvieira)
- **LinkedIn:** [@Glauber Vieira](https://www.linkedin.com/in/glaubervieira/)