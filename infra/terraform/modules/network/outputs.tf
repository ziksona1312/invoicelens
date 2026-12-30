output "name" {
  description = "Name of the network, for the other modules to join."
  value       = docker_network.this.name
}
