# The whole app on the host that Ansible prepared:  make deploy  (see docs/adr/0008).
# Terraform talks to Docker on that host over SSH, as the ansible user (member of the docker group).
provider "docker" {
  host = var.docker_host
  ssh_opts = [
    "-i", pathexpand(var.ssh_key),
    "-o", "IdentitiesOnly=yes",
    "-o", "StrictHostKeyChecking=no",
    "-o", "UserKnownHostsFile=/dev/null",
    "-o", "LogLevel=ERROR",
  ]
}

locals {
  name = "invoicelens-${var.environment}"
}

module "network" {
  source = "../../modules/network"
  name   = local.name
}

module "database" {
  source       = "../../modules/database"
  name_prefix  = local.name
  network_name = module.network.name
  password     = var.postgres_password
}

module "queue" {
  source       = "../../modules/queue"
  name_prefix  = local.name
  network_name = module.network.name
}

module "storage" {
  source       = "../../modules/storage"
  name_prefix  = local.name
  network_name = module.network.name
  secret_key   = var.s3_secret_key
}

module "app" {
  source       = "../../modules/app"
  name_prefix  = local.name
  network_name = module.network.name
  image        = var.app_image
  api_port     = var.api_port
  worker_count = var.worker_count

  database_url    = module.database.url
  redis_url       = module.queue.url
  s3_endpoint_url = module.storage.endpoint_url
  s3_access_key   = "invoicelens"
  s3_secret_key   = var.s3_secret_key

  # The app starts only after the database, queue and storage report healthy.
  depends_on = [module.database, module.queue, module.storage]
}
