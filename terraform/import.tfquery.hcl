list "aws_instance" "k8s-servers" {
  provider = aws
  config {
    filter {
      name = "Managed"
      values = [ "by Terraform" ]
    }
  }
}
