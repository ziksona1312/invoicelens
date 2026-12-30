# One private network per environment. Containers find each other by alias on it
# (postgres, redis, storage), so the app config is the same as in docker-compose.yml.
resource "docker_network" "this" {
  name   = var.name
  driver = "bridge"
}
