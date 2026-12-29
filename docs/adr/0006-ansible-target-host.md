# ADR 0006: Ansible provisions a local systemd container that stands in for a server

Status: accepted (2026-12-15)

## Context

Phase 4 needs a machine to configure: install packages, harden SSH, turn on a firewall, install
Docker Engine. The development machine is Windows 11 with WSL2 and Docker Desktop, the budget is
zero, and everything must be reproducible from the repository.

| Option | Problem |
| --- | --- |
| VirtualBox or Hyper-V VM (Vagrant, Multipass) | Clashes with WSL2/Docker Desktop virtualization, and the VM network is often not reachable from WSL without extra Windows settings |
| A second WSL distro | Shares the network and the VM with Docker Desktop; a second Docker Engine there conflicts with it |
| Free cloud VM | Needs a payment card for verification; not reproducible for a reviewer |
| **Privileged container with systemd and SSH** | Runs wherever Docker runs, starts in seconds, can be thrown away and recreated |

## Decision

- `infra/host/Dockerfile` is Ubuntu 24.04 with systemd as PID 1, an SSH server and an `ansible`
  user with passwordless sudo. `infra/host/compose.yml` runs it privileged with the host cgroup
  namespace (systemd needs both) and publishes SSH on `localhost:2222`.
- Ansible reaches it **over SSH with a key**, exactly as it would reach a VM or a cloud machine.
  Only `inventories/local/hosts.yml` knows it is local; a real server is a new inventory, not new
  roles.
- Roles: `base` (tools), `hardening` (SSH keys only and no root, ufw deny-by-default, fail2ban on
  the systemd journal, unattended security upgrades), `docker` (Docker Engine from Docker's apt
  repository, log rotation). Later: `backup`, `monitoring_agent`.
- **Molecule** tests `site.yml` in a throwaway copy of the same image: converge, then an
  idempotence run that must change nothing, then `verify.yml`, which checks behaviour (effective
  `sshd -T` settings, `ufw status`, running services, a real `docker run hello-world`).
- `ansible-lint` runs with the `production` profile. A separate `ansible` workflow runs lint and
  Molecule when `infra/` changes.

## Consequences

- Honest limitation: it is a container, not a VM. It shares the kernel with Docker Desktop, so
  kernel-level hardening (sysctl, kernel modules, boot settings) is out of scope here, and the
  firewall protects only the container's own network namespace.
- `privileged` is acceptable for a local, throwaway target; it would not be for anything shared.
- The container gets a new SSH host key every time it is recreated, so the local inventory turns
  host-key checking off. A real inventory keeps it on.
- Docker inside the container stores data on a named volume, because Docker on top of the
  container's overlay filesystem does not work reliably.
- Collections come from the `ansible` package on PyPI, not from Galaxy. On 2026-12-29
  galaxy.ansible.com returned HTTP 503 and the CI job failed before any test ran, so the build
  no longer depends on it. The cost is a larger install (about 50 MB instead of 3 MB) and
  collection versions that move with the `ansible` release; `requirements.yml` still records
  the minimum versions the roles need.
