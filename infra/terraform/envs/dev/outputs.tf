output "api_url" {
  description = "Where the API answers, from WSL (the host container publishes this port)."
  value       = "http://localhost:${var.api_port}"
}

output "containers" {
  description = "Containers Terraform manages on the host."
  value       = concat([module.app.api_container], module.app.worker_containers)
}
