resource "aws_instance" "servers_k8s" {
  instance_type               = var.instance_type
  ami                         = var.image_id
  key_name                    = var.key_name
  count                       = var.instance_count
  associate_public_ip_address = true
  vpc_security_group_ids      = [aws_security_group.k8s_security_group.id]

  tags = {
    Name    = "Ansible-Server-$(count.index + 1)"
    Managed = "by Terraform"
  }

}
