output "api_container" {
  description = "Name of the API container."
  value       = docker_container.api.name
}

output "worker_containers" {
  description = "Names of the worker containers."
  value       = docker_container.worker[*].name
}
