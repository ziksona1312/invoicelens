variable "environment" {
  description = "Environment name; becomes part of every container, volume and network name."
  type        = string
}

variable "docker_host" {
  description = "Docker on the target host, e.g. ssh://ansible@localhost:2222."
  type        = string
}

variable "ssh_key" {
  description = "Private key for the SSH connection to the host."
  type        = string
  default     = "~/.ssh/invoicelens_ed25519"
}

variable "app_image" {
  description = "App image pinned by digest."
  type        = string
}

variable "api_port" {
  description = "Port on the host where the API is published."
  type        = number
}

variable "worker_count" {
  description = "Number of worker containers."
  type        = number
  default     = 2
}

# Secrets: generated once by `make tf-secrets` into secrets.auto.tfvars (gitignored).
variable "postgres_password" {
  description = "Database password."
  type        = string
  sensitive   = true
}

variable "s3_secret_key" {
  description = "S3 secret key."
  type        = string
  sensitive   = true
}
