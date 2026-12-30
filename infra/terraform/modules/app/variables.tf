variable "name_prefix" {
  description = "Prefix for container names, e.g. invoicelens-dev."
  type        = string
}

variable "network_name" {
  description = "Network to join."
  type        = string
}

variable "image" {
  description = "App image, pinned by digest: ghcr.io/ziksona1312/invoicelens:<tag>@sha256:<digest>."
  type        = string

  validation {
    condition     = can(regex("@sha256:[0-9a-f]{64}$", var.image))
    error_message = "Pin the image by digest (…:<tag>@sha256:<64 hex>), so exactly the scanned image runs."
  }
}

variable "api_port" {
  description = "Port on the host where the API is published."
  type        = number
}

variable "worker_count" {
  description = "Number of worker containers."
  type        = number
  default     = 2

  validation {
    condition     = var.worker_count >= 1 && var.worker_count <= 8
    error_message = "worker_count must be between 1 and 8."
  }
}

variable "database_url" {
  description = "SQLAlchemy URL of the database."
  type        = string
  sensitive   = true
}

variable "redis_url" {
  description = "URL of the Redis queue."
  type        = string
}

variable "s3_endpoint_url" {
  description = "S3 endpoint of the object storage."
  type        = string
}

variable "s3_bucket" {
  description = "Bucket for uploaded PDFs (the app creates it if missing)."
  type        = string
  default     = "invoices"
}

variable "s3_access_key" {
  description = "S3 access key."
  type        = string
}

variable "s3_secret_key" {
  description = "S3 secret key."
  type        = string
  sensitive   = true
}

variable "log_level" {
  description = "Log level of the API and workers."
  type        = string
  default     = "INFO"
}
