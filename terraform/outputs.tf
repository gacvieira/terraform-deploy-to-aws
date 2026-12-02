output "instance_ips_privado" {
  value = aws_instance.servers_k8s[*].private_ip
}

output "instance_ips_publico" {
  value = aws_instance.servers_k8s[*].public_ip
}

output "instance_ids" {
  description = "IDs das instâncias criadas"
  value       = aws_instance.servers_k8s[*].id
}

#output "bucket_name" {
#   value = aws_s3_bucket.meu_bucket.id
#}
