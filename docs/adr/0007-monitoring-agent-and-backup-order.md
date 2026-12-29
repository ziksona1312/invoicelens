# ADR 0007: node_exporter from the upstream release; the backup role waits for Terraform

Status: accepted (2026-12-29)

## Context

Phase 4b adds two Ansible roles to the host: a metrics agent for Prometheus and a database
backup. Two questions came up.

1. Where does node_exporter come from? Ubuntu 24.04 packages an older version
   (`prometheus-node-exporter`); the upstream project publishes release archives on GitHub with a
   `sha256sums.txt` file.
2. The backup role runs `pg_dump` on the host, but the database does not run there yet. It runs
   in `docker compose` on the development machine until Terraform deploys the stack (phase 5).

## Decision

- **node_exporter 1.13.1 from the upstream release**, downloaded by `get_url` and checked against
  the SHA-256 pinned in `roles/monitoring_agent/defaults/main.yml` (copied from the release's
  `sha256sums.txt` and verified by downloading the archive). Same rule as the SHA-pinned GitHub
  Actions (ADR 0005): nothing is installed that does not match a hash written in the repository.
- Each version unpacks into its own directory under `/opt/node_exporter`; `/usr/local/bin/node_exporter`
  is a link to the running one, so an upgrade or a rollback changes one variable.
- It runs as its own system user without a login shell, under a systemd unit with
  `NoNewPrivileges`, `ProtectSystem=strict`, `ProtectHome` and `PrivateTmp`.
- It listens on port 9100, but the firewall keeps that port closed unless
  `monitoring_agent_allowed_sources` lists who may scrape it (phase 6 adds Prometheus).
- **The backup role moves to after phase 5.** Written now, it could only be tested against a
  database invented for the test. After Terraform it is written against the real one, together
  with Ansible Vault for the storage credentials and a timed restore drill.

## Consequences

- A new node_exporter version is a deliberate change: new version, new checksums, a PR that
  Molecule tests. Dependabot does not see it.
- The download needs github.com from the host; an offline host would need a local mirror.
- Molecule checks behaviour: the service runs, `/metrics` answers with version 1.13.1 and real
  memory data, and `ufw status` does not list 9100.
