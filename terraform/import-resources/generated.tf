# __generated__ by Terraform
# Please review these resources and move them into your main configuration files.

# __generated__ by Terraform
resource "aws_instance" "server2" {
  ami                                  = "ami-0b6c6ebed2801a5cb"
  associate_public_ip_address          = true
  instance_initiated_shutdown_behavior = "stop"
  instance_type                        = "t2.medium"
  key_name                             = "ansible-class-nti04"
  security_groups                      = ["gavtech-security-group"]
  tags = {
    Managed = "by Terraform"
    Name    = "Ansible-Server-$(count.index + 1)"
  }
  vpc_security_group_ids      = ["sg-02230c132aa3ee989"]
}

# __generated__ by Terraform
resource "aws_instance" "server3" {
  ami                                  = "ami-0b6c6ebed2801a5cb"
  associate_public_ip_address          = true
  instance_initiated_shutdown_behavior = "stop"
  instance_type                        = "t2.medium"
  key_name                             = "ansible-class-nti04"
  tags = {
    Managed = "by Terraform"
    Name    = "Ansible-Server-$(count.index + 1)"
  }
  vpc_security_group_ids      = ["sg-02230c132aa3ee989"]
}

# __generated__ by Terraform
resource "aws_instance" "server1" {
  ami                                  = "ami-0b6c6ebed2801a5cb"
  associate_public_ip_address          = true
  instance_type                        = "t2.medium"
  key_name                             = "ansible-class-nti04"
  security_groups                      = ["gavtech-security-group"]
  tags = {
    Managed = "by Terraform"
    Name    = "Ansible-Server-$(count.index + 1)"
  }
  vpc_security_group_ids      = ["sg-02230c132aa3ee989"]
}
