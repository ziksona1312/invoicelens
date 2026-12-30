# The API and the workers run the same image (the one CI built, scanned and published to GHCR).
resource "docker_image" "app" {
  name         = var.image
  keep_locally = true
}

locals {
  env = [
    "DATABASE_URL=${var.database_url}",
    "REDIS_URL=${var.redis_url}",
    "S3_ENDPOINT_URL=${var.s3_endpoint_url}",
    "S3_BUCKET=${var.s3_bucket}",
    "AWS_ACCESS_KEY_ID=${var.s3_access_key}",
    "AWS_SECRET_ACCESS_KEY=${var.s3_secret_key}",
    "LOG_LEVEL=${var.log_level}",
  ]
}

resource "docker_container" "api" {
  name    = "${var.name_prefix}-api"
  image   = docker_image.app.image_id
  restart = "unless-stopped"
  env     = local.env

  networks_advanced {
    name = var.network_name
  }

  # The only published port: the database, Redis and storage stay on the private network.
  # Ports Docker publishes bypass ufw, so nothing else is published (docs/adr/0008).
  ports {
    internal = 8000
    external = var.api_port
  }

  # Wait for the image's own HEALTHCHECK (GET /healthz) to pass.
  wait         = true
  wait_timeout = 120
}

resource "docker_container" "worker" {
  count = var.worker_count

  name    = "${var.name_prefix}-worker-${count.index + 1}"
  image   = docker_image.app.image_id
  restart = "unless-stopped"
  env     = local.env
  command = ["python", "-m", "app.service.worker"]

  networks_advanced {
    name = var.network_name
  }

  healthcheck {
    test         = local.worker_healthcheck.test
    interval     = local.worker_healthcheck.interval
    timeout      = local.worker_healthcheck.timeout
    retries      = local.worker_healthcheck.retries
    start_period = local.worker_healthcheck.start_period
  }

  lifecycle {
    replace_triggered_by = [terraform_data.worker_healthcheck]
  }
}

# The image's healthcheck calls the API on port 8000, which a worker does not serve.
# A worker is healthy when it can reach Redis, where it takes its jobs from. Every field is set:
# with test = ["NONE"] alone, Docker keeps the image's timings and every plan shows a diff.
locals {
  worker_healthcheck = {
    test         = ["CMD", "python", "-c", "import os, redis; redis.Redis.from_url(os.environ['REDIS_URL']).ping()"]
    interval     = "30s"
    timeout      = "5s"
    retries      = 3
    start_period = "10s"
  }
}

# Docker cannot change the healthcheck of an existing container, but the provider (4.7.0) plans
# it as an in-place update and reports success without changing anything, so the next plan shows
# the same diff. This resource changes whenever the healthcheck does, and replace_triggered_by
# then recreates the workers instead.
resource "terraform_data" "worker_healthcheck" {
  input = local.worker_healthcheck
}
