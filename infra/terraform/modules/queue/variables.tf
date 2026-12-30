variable "name_prefix" {
  description = "Prefix for container and volume names, e.g. invoicelens-dev."
  type        = string
}

variable "network_name" {
  description = "Network to join."
  type        = string
}

variable "image" {
  description = "Redis image."
  type        = string
  default     = "redis:8-alpine"
}
