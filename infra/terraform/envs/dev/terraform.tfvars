environment = "dev"
docker_host = "ssh://ansible@localhost:2222"
api_port    = 8080

# The release image from GHCR, pinned by digest (docker pull prints it as "Digest:").
app_image = "ghcr.io/ziksona1312/invoicelens:0.4.0@sha256:4cf1b2aa141b7855e9c78eeab0b6a0203699ff85b025ea28ee8fdd405198bd93"

worker_count = 2
