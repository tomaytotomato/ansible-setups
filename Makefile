VENV := $(HOME)/.venvs/ansible
ACT  := . $(VENV)/bin/activate &&

.DEFAULT_GOAL := help

.PHONY: help deps lint check run tags media-check media-run media-tags

help: ## Show this help
	@awk 'BEGIN {FS = ":.*##"; printf "Targets:\n"} /^[a-zA-Z_-]+:.*##/ { printf "  %-15s %s\n", $$1, $$2 }' $(MAKEFILE_LIST)

deps: ## Bootstrap the Python venv and install Ansible + collections
	./pre-setup.sh

lint: ## Run yamllint and ansible-lint inside the venv
	$(ACT) yamllint . && ansible-lint

check: ## Dry-run the site playbook (--check --diff)
	$(ACT) ansible-playbook site.yml --check --diff

run: ## Run the site playbook
	$(ACT) ansible-playbook site.yml

tags: ## List all tags available in the site playbook
	$(ACT) ansible-playbook site.yml --list-tags

# Media Server Targets
media-check: ## Dry-run the media-server playbook (--check --diff)
	$(ACT) ansible-playbook media-server.yml --check --diff

media-run: ## Run the media-server playbook
	$(ACT) ansible-playbook media-server.yml

media-tags: ## List all tags in media-server playbook
	$(ACT) ansible-playbook media-server.yml --list-tags

media-system: ## Run only system setup (swap, docker, etc.)
	$(ACT) ansible-playbook media-server.yml --tags system

media-stack: ## Run only media automation stack
	$(ACT) ansible-playbook media-server.yml --tags media

media-privacy: ## Run only privacy/security tools
	$(ACT) ansible-playbook media-server.yml --tags privacy
