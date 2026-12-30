variable "name_prefix" {
  description = "Prefix for container and volume names, e.g. invoicelens-dev."
  type        = string
}

variable "network_name" {
  description = "Network to join."
  type        = string
}

variable "image" {
  description = "SeaweedFS image."
  type        = string
  default     = "chrislusf/seaweedfs:4.59"
}

variable "access_key" {
  description = "S3 access key, shared by the server and the app."
  type        = string
  default     = "invoicelens"
}

variable "secret_key" {
  description = "S3 secret key, shared by the server and the app."
  type        = string
  sensitive   = true
}
