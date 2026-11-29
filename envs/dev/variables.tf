variable "project" {
  description = "Nom du projet."
  type        = string
  default     = "novasphere"
}

variable "owner" {
  description = "Propriétaire (tag Owner)."
  type        = string
}

variable "environment" {
  description = "Environnement : dev ou prod."
  type        = string

  validation {
    condition     = contains(["dev", "prod"], var.environment)
    error_message = "environment doit valoir \"dev\" ou \"prod\"."
  }
}

variable "region" {
  description = "Région AWS (le Learner Lab impose us-east-1)."
  type        = string
  default     = "us-east-1"
}

variable "vpc_cidr" {
  description = "CIDR du VPC de l'environnement."
  type        = string
}

variable "instance_type" {
  description = "Type d'instance."
  type        = string
  default     = "t3.micro"
}

variable "min_size" {
  description = "Nombre minimum d'instances."
  type        = number
  default     = 2
}

variable "max_size" {
  description = "Nombre maximum d'instances."
  type        = number
  default     = 4
}

variable "ami_name_pattern" {
  description = "Motif du nom de l'AMI Amazon Linux 2023. Voir README (épingler pour un plan vide stable)."
  type        = string
  default     = "al2023-ami-2023.*-kernel-6.1-x86_64"
}

variable "app_secret" {
  description = "Secret applicatif (écrit dans Parameter Store en écriture seule)."
  type        = string
  # pas de valeur par défaut pour le secret
  ephemeral = true
  sensitive = true
}

variable "app_secret_version" {
  description = "À incrémenter pour faire réécrire le secret (value_wo ne se compare pas)."
  type        = number
  default     = 1
}
