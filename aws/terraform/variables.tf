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

variable "db_username" {
  description = "Administrateur PostgreSQL"
  type        = string
  default     = "dbadmin"
}

variable "db_password" {
  description = "Mot de passe PostgreSQL, a passer par TF_VAR_db_password"
  type        = string
  sensitive   = true

  validation {
    condition     = can(regex("^[A-Za-z0-9_-]{12,64}$", var.db_password))
    error_message = "12 a 64 caracteres : lettres, chiffres, tiret ou underscore."
  }
}

variable "db_multi_az" {
  description = "Replique RDS dans la seconde zone (bonus, double le cout)"
  type        = bool
  default     = false
}

variable "instance_profile_name" {
  description = "Vide : creer un role IAM. Learner Lab : LabInstanceProfile"
  type        = string
  default     = ""
}

variable "soc_enabled" {
  description = "Creer les machines Wazuh et Shuffle (false pour economiser)"
  type        = bool
  default     = true
}

variable "wazuh_instance_type" {
  description = "Wazuh demande au moins 8 Go de RAM"
  type        = string
  default     = "t3.large"
}

variable "shuffle_instance_type" {
  description = "Shuffle tourne dans Docker, 4 Go conseilles"
  type        = string
  default     = "t3.medium"
}
