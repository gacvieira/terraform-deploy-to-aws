resource "aws_security_group" "k8s_security_group" {
  name        = "gavtech-security-group"
  description = "Security Group do cluster Kubernetes"

  ingress {
    description = "SSH"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "API Kubernetes"
    protocol    = "tcp"
    from_port   = 6443
    to_port     = 6443
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "API ETCD"
    protocol    = "tcp"
    from_port   = 2379
    to_port     = 2380
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "API kubelet"
    protocol    = "tcp"
    from_port   = 10250
    to_port     = 10250
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "kube-scheduler"
    protocol    = "tcp"
    from_port   = 10259
    to_port     = 10259
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "kube-controller-manager"
    protocol    = "tcp"
    from_port   = 10257
    to_port     = 10257
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "service-node-port"
    protocol    = "tcp"
    from_port   = 30000
    to_port     = 32767
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "http-port"
    protocol    = "tcp"
    from_port   = 32222
    to_port     = 32222
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "prometheus-port"
    protocol    = "tcp"
    from_port   = 32111
    to_port     = 32111
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "bgp-port"
    protocol    = "tcp"
    from_port   = 179
    to_port     = 179
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name      = "GAVTech-Security-Group"
    Managedby = "Terraform"
  }
}
