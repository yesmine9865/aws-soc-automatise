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
