variable "name_prefix" {
  description = "Prefix for container and volume names, e.g. invoicelens-dev."
  type        = string
}

variable "network_name" {
  description = "Network to join."
  type        = string
}

variable "image" {
  description = "PostgreSQL image."
  type        = string
  default     = "postgres:17-alpine"
}

variable "user" {
  description = "Database user."
  type        = string
  default     = "invoicelens"
}

variable "db_name" {
  description = "Database name."
  type        = string
  default     = "invoicelens"
}

variable "password" {
  description = "Database password."
  type        = string
  sensitive   = true
}
