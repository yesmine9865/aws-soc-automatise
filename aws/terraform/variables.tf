variable "region" {
  description = "Region AWS (us-east-1 pour un Learner Lab)"
  type        = string
  default     = "us-east-1"
}

variable "project" {
  description = "Prefixe utilise dans le nom des ressources"
  type        = string
  default     = "cloud-soc"
}

variable "vpc_cidr" {
  description = "Plage d'adresses du VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "admin_cidr" {
  description = "Adresse IP publique autorisee en SSH, au format x.x.x.x/32"
  type        = string

  validation {
    condition     = can(cidrhost(var.admin_cidr, 0)) && var.admin_cidr != "0.0.0.0/0"
    error_message = "Donner une adresse au format x.x.x.x/32, jamais 0.0.0.0/0."
  }
}

variable "ssh_public_key" {
  description = "Chemin de la cle SSH publique"
  type        = string
  default     = "~/.ssh/cloud-lab.pub"
}
