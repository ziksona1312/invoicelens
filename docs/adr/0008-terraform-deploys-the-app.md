# ADR 0008: Terraform deploys the app onto the host that Ansible prepared

Status: accepted (2026-12-30)

## Context

Phase 4 turned a bare Ubuntu host into a hardened Docker host with Ansible. The app still ran
only through `docker compose` on the development machine. Phase 5 puts it on the host, from code,
so that it can be destroyed and recreated with one command each.

## Decision

- **Split of work.** Ansible prepares the machine (packages, SSH, firewall, Docker, node_exporter).
  Terraform declares what runs on it: one network, three volumes, Postgres, Redis, SeaweedFS, the API
  and the workers. Neither tool does the other's job.
- **Terraform 1.17 with the `kreuzwerker/docker` provider (`~> 4.7`).** The provider talks to Docker on
  the host over SSH (`ssh://ansible@localhost:2222`) with the same key as Ansible; `ansible` is in
  the `docker` group. The provider lock file `.terraform.lock.hcl` is committed. The code also
  validates with OpenTofu.
- **Modules per part** (`network`, `database`, `queue`, `storage`, `app`) and one root per
  environment under `infra/terraform/envs/`. Containers keep the network aliases of
  `docker-compose.yml` (`postgres`, `redis`, `storage`), so the app needs no new configuration.
- **The app image is pinned by digest** (`invoicelens:0.4.0@sha256:…`), checked by a variable
  validation. Only the image that the release workflow scanned with Trivy can run. Same rule as the
  SHA-pinned GitHub Actions (ADR 0005).
- **Start order from health, not from guesses.** Postgres, Redis and SeaweedFS have healthchecks and
  `wait = true`; the app module `depends_on` them, so the API starts only when they report healthy.
- **Only the API is published** (host port 8080). Ports that Docker publishes are written into
  iptables by Docker itself and bypass ufw, so a published database port would be open even with
  ufw denying it. The database, Redis and storage stay on the private network.
- **Secrets** (database password, S3 key) are generated once per environment by `make tf-secrets`
  into `secrets.auto.tfvars`, mode 600, gitignored. Inputs and outputs that carry them are
  `sensitive`, so plans and logs show `(sensitive value)`.

## Consequences

- The secrets also end up in the Terraform **state** (container environment), in plain text. State is
  gitignored and stays on the development machine for now; moving it to an S3 backend with locking
  is the next step (phase 5b).
- `terraform destroy` removes the volumes too, so the data of that environment is gone. That is the
  point for a demo environment (destroy, apply, measure); a real environment would protect them.
- Dependabot does not see the image tags inside Terraform variables (Postgres, Redis, SeaweedFS);
  they are updated by hand, together with `docker-compose.yml`.
- In a cloud, Terraform would also create the server itself. Here the server is the local container
  from ADR 0006, so Terraform starts at Docker. The modules would not change; the provider host would.

## What the first runs showed (2026-12-30)

- **A second plan must show no changes**, the Terraform version of Ansible's `changed=0`. The first
  version set the workers' healthcheck to `test = ["NONE"]` only; Docker kept the image's timings
  (15 s, 5 s, 20 s, 3) and every plan wanted to change them back. Fix: a real worker healthcheck
  (it can reach Redis) with every field set.
- **The provider reported a change it did not make.** Docker cannot change the healthcheck of an
  existing container, yet `kreuzwerker/docker` 4.7.0 planned it as an in-place update, printed
  `Modifications complete` and kept the container ID; `docker inspect` on the host still showed
  `["NONE"]`, and the next plan showed the same diff. Fix: the healthcheck lives in a
  `terraform_data` resource and the workers have `replace_triggered_by` on it, so a change recreates
  them. `replace_triggered_by` does not fire when that resource is first created, so the existing
  workers were replaced once by hand with `terraform apply -replace=...`.
- **Measured:** `terraform destroy` removed all 15 resources; `terraform apply` brought them back in
  16 s (images already on the host, `keep_locally = true`), all six containers healthy, and
  `make load` on port 8080 gave the same result as the local stack: 50 new documents in 19.9 s,
  19 approved and 31 for review, 34/50 decisions matching ground truth.
