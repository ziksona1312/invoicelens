resource "docker_image" "seaweedfs" {
  name         = var.image
  keep_locally = true
}

resource "docker_volume" "data" {
  name = "${var.name_prefix}-s3data"
}

# SeaweedFS: master + volume + filer + S3 gateway in one container (see docs/adr/0004).
resource "docker_container" "storage" {
  name    = "${var.name_prefix}-storage"
  image   = docker_image.seaweedfs.image_id
  restart = "unless-stopped"
  command = ["server", "-ip.bind=0.0.0.0", "-dir=/data", "-s3", "-s3.port=8333", "-master.volumeSizeLimitMB=1024"]

  env = [
    "AWS_ACCESS_KEY_ID=${var.access_key}",
    "AWS_SECRET_ACCESS_KEY=${var.secret_key}",
  ]

  networks_advanced {
    name    = var.network_name
    aliases = ["storage"]
  }

  volumes {
    volume_name    = docker_volume.data.name
    container_path = "/data"
  }

  healthcheck {
    # Any HTTP answer from the S3 gateway (even 403 without credentials) means it is up.
    test         = ["CMD-SHELL", "wget -q -S -O /dev/null http://127.0.0.1:8333/ 2>&1 | grep -q 'HTTP/'"]
    interval     = "5s"
    timeout      = "5s"
    retries      = 20
    start_period = "10s"
  }

  wait         = true
  wait_timeout = 180
}
