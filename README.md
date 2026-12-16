# ?? Cluster Kubernetes na AWS com Terraform e Ansible

![Terraform](https://img.shields.io/badge/Terraform-1.12-844FBA?logo=terraform&logoColor=white)
![Ansible](https://img.shields.io/badge/Ansible-2.17-EE0000?logo=ansible&logoColor=white)
![Kubernetes](https://img.shields.io/badge/Kubernetes-kubeadm-326CE5?logo=kubernetes&logoColor=white)
![AWS](https://img.shields.io/badge/AWS-EC2-FF9900)
![Ubuntu](https://img.shields.io/badge/Ubuntu-24.04-E95420?logo=ubuntu&logoColor=white)

Provisionamento de um cluster Kubernetes com **kubeadm** na **Amazon AWS**, usando **Terraform** (Infraestrutura como Código) e **Ansible** (Gerenciamento de Configuração), com o objetivo final de publicar uma aplicação no cluster.

## ?? Índice

- [Arquitetura](#-arquitetura)
- [Tecnologias](#-tecnologias)
- [Pré-requisitos](#-pré-requisitos)
- [Etapa 1: Infraestrutura com Terraform](#-etapa-1-infraestrutura-com-terraform)
- [Destruindo o ambiente](#-destruindo-o-ambiente)
- [Referências](#-referências)

## ?? Arquitetura

```mermaid
flowchart LR
    U["?? Sua máquina<br/>Terraform + Ansible"] --> AWS
    subgraph AWS["AWS (us-east-1)"]
        CP["Control Plane<br/>t3.medium"]
        W1["Worker 1<br/>t3.medium"]
        W2["Worker 2<br/>t3.medium"]
        CP --- W1
        CP --- W2
    end
```

| Item | Valor |
|---|---|
| Instâncias | 3 x EC2 `t3.medium` (1 control plane e 2 workers) |
| Região | `us-east-1` |
| Sistema operacional | Ubuntu 24.04 |
| AMI | `ami-0b6c6ebed2801a5cb` |
| Chave SSH | `ubuntu-ssh-key` |

> [!WARNING]
> Estes recursos **geram cobrança** na sua conta AWS. Ao terminar os testes, [destrua o ambiente](#-destruindo-o-ambiente).

## ?? Tecnologias

| Ferramenta | Função |
|---|---|
| Terraform | Provisionamento da infraestrutura |
| Ansible | Configuração dos servidores |
| Kubeadm | Criação do cluster Kubernetes |
| Docker | Containers |
| Calico | Rede dos pods (CNI) |

## ? Pré-requisitos

### Ambiente local

- Ubuntu 24.04 ou superior (pode ser via WSL)
- [Terraform](https://developer.hashicorp.com/terraform/install) 1.12
- [Ansible](https://docs.ansible.com/projects/ansible/latest/installation_guide/installation_distros.html) (ansible-core) 2.17.14
- Python 3.10 a 3.12 (exigido pelo ansible-core 2.17)
- [AWS CLI](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html)

Confira as versões instaladas:

```bash
terraform version
ansible --version
python3 --version
aws --version
```

### Conta AWS

- Usuário IAM com [acesso programático](https://docs.aws.amazon.com/cli/latest/userguide/cli-authentication-user.html) e permissão para criar os recursos do projeto
- Par de chaves SSH chamado `ubuntu-ssh-key` na região `us-east-1`

## ?? Etapa 1: Infraestrutura com Terraform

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

> [!CAUTION]
> Nunca envie suas credenciais ou o arquivo `.pem` para o repositório.

### 2. Crie a chave SSH

Pule este passo se a chave já existir.

```bash
mkdir -p ~/.ssh
aws ec2 create-key-pair \
  --region us-east-1 \
  --key-name ubuntu-ssh-key \
  --query 'KeyMaterial' \
  --output text > ~/.ssh/ubuntu-ssh-key.pem
chmod 400 ~/.ssh/ubuntu-ssh-key.pem
```

> [!NOTE]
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

Faça o clone do projeto no Github.

```bash
git clone https://github.com/gacvieira/terraform-deploy-to-aws.git
```
Lista dos Arquivos do Terraform

| Arquivo | Descrição |
|---|---|
| provider.tf | Informações do provider utilizado |
| compute.tf | Informações de computação/servidores |
| security.tf | Configurações do Security Group |
| variables.tf | Definições das variavéis |
| terraform.tfvars | Definições dos valores das variavéis |
| output.tf | Definições de outputs |

Execute os comandos no diretório que contém os arquivos `.tf`:

```bash
$ cd terraform-deploy-to-aws
$ terraform init       # baixa os providers
$ terraform fmt        # format os arquivos do diretório corrente do terraform 
$ terraform validate   # valida a sintaxe
$ terraform plan       # mostra o que será criado
$ terraform apply      # cria os recursos (confirme com "yes")
```

### 5. Verifique as instâncias criadas.

```bash
aws ec2 describe-instances \
  --region us-east-1 \
  --filters "Name=instance-state-name,Values=running" \
  --query 'Reservations[].Instances[].[InstanceId,InstanceType,PublicIpAddress]' \
  --output table
```

Para acessar um servidor:

```bash
ssh -i ~/.ssh/ubuntu-ssh-key.pem ubuntu@<IP_PUBLICO>
```
## ?? Etapa 2: Gestão de configuração com Ansible

Após realizar o deploy da infraestrutura com o Terraform, é hora de realizar as configurações dentro das instancias, instalando os requisitos necessários para rodar um cluster Kubernetes via kubeadm. No Ansibe, utilizei o **ansible-galaxy** para gerar as estruturas das pastas com o nome de casa role que será executada, utilizei os seguintes módulos: apt, deb822_repository, dpkg_selections, replace, shell, command, file, blockinfile, debug e add_host.

## Estrutura de pastas

```text
install-k8s/
    ??? .ansible.cfg
    ??? hosts.ini
    ??? main.yml
    ??? roles/
        ??? create-cluster/
        ?   ??? README.md
        ?   ??? defaults
        ?   ?   ??? main.yml
        ?   ??? handlers
        ?   ?   ??? main.yml
        ?   ??? meta
        ?   ?   ??? main.yml
        ?   ??? tasks
        ?   ?   ??? init-cluster.yml
        ?   ?   ??? main.yml
        ?   ??? tests
        ?   ?   ??? inventory
        ?   ?   ??? test.yml
        ?   ??? vars
        ?       ??? main.yml
        ??? install-k8s/
        ?   ??? README.md
        ?   ??? defaults
        ?   ?   ??? main.yml
        ?   ??? handlers
        ?   ?   ??? main.yml
        ?   ??? meta
        ?   ?   ??? main.yml
        ?   ??? tasks
        ?   ?   ??? install.yml
        ?   ?   ??? main.yml
        ?   ??? tests
        ?   ?   ??? inventory
        ?   ?   ??? test.yml
        ?   ??? vars
        ?       ??? main.yml
        ??? join-workers/
            ??? README.md
            ??? defaults
            ?   ??? main.yml
            ??? handlers
            ?   ??? main.yml
            ??? meta
            ?   ??? main.yml
            ??? tasks
            ?   ??? join-cluster.yml
            ?   ??? main.yml
            ??? tests
            ?   ??? inventory
            ?   ??? test.yml
            ??? vars
                ??? main.yml
```

### 2.1. Preencha o arquivo de inventário do ansible (hosts.ini) 

Com a saída de **output** do "terraform apply" ou a saída do comando "aws ec2 describe-instances", escolha 1 dos IPs para ser o Master e os outros para serem Workers no arquivo de inventário do ansible **hosts.ini**, conforme abaixo:

```text
[k8s-master]
54.88.185.174

[k8s-workers]
54.172.99.44
54.242.95.252

[k8s-workers:vars]
K8S_MASTER_NODE_IP=172.31.27.140
K8S_API_SECURE_PORT=6443
```
Após cadastro dos IPs dos hosts, é hora de carregar a chave SSH para o Agent SSH para que o ansible consiga conectar via SSH nas instâncias da Amazon AWS, e execute as tarefas via Python.

```bash
$ eval $(ssh-agent -s)
$ ssh-add ~/.ssh/ubuntu-ssh-key.pem
```

```bash
$ cd ansible/install-k8s/
$ $ ansible-playbook -i hosts main.yml
```


## ?? Destruindo o ambiente

No mesmo diretório do Terraform:

```bash
terraform destroy
```

## ?? Referências

- [Instalação do Terraform](https://developer.hashicorp.com/terraform/install)
- [Instalação do Ansible](https://docs.ansible.com/projects/ansible/latest/installation_guide/installation_distros.html)
- [Instalação do AWS CLI](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html)
- [Autenticação com usuário IAM](https://docs.aws.amazon.com/cli/latest/userguide/cli-authentication-user.html)
- [Variáveis de ambiente do AWS CLI](https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-envvars.html)
- [Install kubeadm](https://kubernetes.io/docs/setup/production-environment/tools/kubeadm/install-kubeadm/)
- [Create a cluster with kubeadm](https://kubernetes.io/docs/setup/production-environment/tools/kubeadm/create-cluster-kubeadm/)
- [Install Docker as a container runtime](https://kubernetes.io/docs/setup/production-environment/container-runtimes/#docker)
- [Install Calico for networking](https://docs.tigera.io/calico/latest/getting-started/kubernetes/self-managed-onprem/onpremises#install-calico-with-kubernetes-api-datastore-50-nodes-or-less)