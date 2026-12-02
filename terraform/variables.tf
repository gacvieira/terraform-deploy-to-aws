variable "region" {
  type        = string
  description = "Regiao onde o recurso da AWS será disponibilizado"
}

variable "profile" {
  type        = string
  description = "Perfil da conta da AWS"
  default     = "default"
}

variable "security_group" {
  type        = string
  description = "Security Group Name AWS"
  default     = "gacvtec-sg"
}

variable "instance_type" {
  type        = string
  description = "Tipo de instancia a ser criada na AWS"
  validation {
    condition     = var.instance_type == "t3.medium"
    error_message = "Somente são permitidas instâncias do tipo t3.medium."
  }
}

variable "image_id" {
  type        = string
  description = "Imagem a ser utilizada na instancia"
}

variable "key_name" {
  type        = string
  description = "Chave a ser utilizada na instancia"
}

variable "instance_count" {
  type        = number
  description = "Quantidade de instancias a serem criadas"
  default     = "1"
}
