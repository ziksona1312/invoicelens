# Run from WSL2 / Linux / macOS. `make help` lists targets.
PY ?= python3
N ?= 300
SEED ?= 42

.PHONY: help install lint test data eval demo up down logs load ssh-key host-up host-down host-ssh ansible-deps provision ansible-lint molecule clean

help:
	@grep -E '^[a-z-]+:.*## ' Makefile | sed 's/:.*## /\t/'

install: ## Create .venv and install the project with dev, service and infra tools
	$(PY) -m venv .venv && .venv/bin/pip install -e ".[dev,service,infra]" && .venv/bin/pre-commit install || true

lint: ## Ruff lint + format check + mypy type check
	ruff check app tools eval tests && ruff format --check app tools eval tests
	mypy app tools eval

test: ## Unit + end-to-end tests
	$(PY) -m pytest -q

data: ## Generate the synthetic dataset (N=300 SEED=42)
	rm -rf data/synth && $(PY) -m tools.synth.generate --n $(N) --out data/synth --seed $(SEED)

eval: ## Measure accuracy and write eval/report.md
	$(PY) -m eval.run_eval --data data/synth --report eval/report.md

demo: data eval ## Generate data and print the report

up: ## Start the whole stack in Docker (creates .env from .env.example the first time)
	@test -f .env || (cp .env.example .env && echo "Created .env from .env.example")
	docker compose up -d --build
	@echo "API: http://localhost:8000/docs   Review: http://localhost:8000/review"

down: ## Stop the stack (data is kept in Docker volumes)
	docker compose down

logs: ## Follow API and worker logs
	docker compose logs -f api worker

load: ## Upload 50 generated invoices to the running stack and check decisions
	$(PY) -m tools.load_demo --n 50

# ---------- phase 4: Ansible (run from WSL, Docker Desktop on)
ANSIBLE_DIR := infra/ansible
SSH_KEY := $(HOME)/.ssh/invoicelens_ed25519
SSH_OPTS := -i $(SSH_KEY) -p 2222 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR

ssh-key: ## Create the SSH key Ansible logs in with (once)
	@test -f $(SSH_KEY) || ssh-keygen -t ed25519 -N "" -C "invoicelens-ansible" -f $(SSH_KEY)

host-up: ssh-key ## Start the local "server" container and wait until SSH answers on localhost:2222
	docker compose -f infra/host/compose.yml up -d --build
	@echo "Waiting for SSH on localhost:2222 ..."
	@for i in $$(seq 1 60); do \
		if ssh $(SSH_OPTS) -o BatchMode=yes -o ConnectTimeout=2 ansible@localhost true 2>/dev/null; then \
			echo "SSH is ready after $$i s"; exit 0; \
		fi; \
		sleep 1; \
	done; \
	echo "SSH did not answer within 60 s. Look at: docker compose -f infra/host/compose.yml logs" >&2; exit 1

host-down: ## Stop the local server (add -v to wipe it: docker compose -f infra/host/compose.yml down -v)
	docker compose -f infra/host/compose.yml down

host-ssh: ## Open a shell on the local server over SSH
	ssh $(SSH_OPTS) ansible@localhost

ansible-deps: ## Only with ansible-core alone: install collections from Galaxy (make install already bundles them)
	cd $(ANSIBLE_DIR) && ansible-galaxy collection install -r requirements.yml

provision: ## Run the playbook against the local server (run it twice: the 2nd run must report changed=0)
	cd $(ANSIBLE_DIR) && ansible-playbook site.yml

ansible-lint: ## Lint the Ansible code
	cd $(ANSIBLE_DIR) && ansible-lint

molecule: ## Test the playbook in a throwaway container: converge, idempotence, verify
	docker build -t invoicelens-host:local infra/host
	cd $(ANSIBLE_DIR) && molecule test

clean:
	rm -rf data .pytest_cache .ruff_cache **/__pycache__
