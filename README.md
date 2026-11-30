# Dev Setup - Kubuntu 🐧

This repository contains scripts, configs and Ansible that I use to setup my development environment.

This has been designed for Kubuntu (25.04+) 🖳 however if you use regular Ubuntu it should still work ok.

Tools I mainly use are:

- Java and Maven (provisioned with SDKMAN) ♨️
- Docker 🐋
- Node (provisioned with nvm)
- LinuxBrew 🍺
- Bash (with BashIT plugin)

| Distro  | Version(s) | CPU                | SKU                                        |
|---------|------------|--------------------|--------------------------------------------|
| Kubuntu | 25.04      | Intel/ARM (64-bit) | [Desktop](https://kubuntu.org/getkubuntu/) |

`site.yml` applies one role per tool from `roles/`, in order: system roles
first (`core`, `snap`, `docker`, `git` and the desktop apps), then the
per-user roles (`nodejs`, `sdkman`, `java`, `bash`).

The `virtualization` role (QEMU/KVM) is opt-in. It is tagged `never`, so a
normal run skips it; add `--tags virtualization` to include it.

**Note** some programs are installed using snap.

Text shell customization assumes you're using bash.

GUI shell customization assumes you're using KDE on desktop Linux.

# Onboarding

One-command flow for a fresh machine:

1. Bootstrap the Python venv and install Ansible + collections:

   ```shell
   ./pre-setup.sh
   ```

2. Activate the venv in your current shell:

   ```shell
   source ~/.venvs/ansible/bin/activate
   ```

3. Run the site playbook (prompts for sudo password):

   ```shell
   ansible-playbook site.yml -K
   ```

4. Optional post-install tweaks:

   ```shell
   ./post-setup.sh
   ```

# Common commands

| Command                                          | What it does                                    |
|--------------------------------------------------|-------------------------------------------------|
| `make lint`                                      | Run yamllint and ansible-lint inside the venv   |
| `make check`                                     | Dry-run the site playbook (`--check --diff`)    |
| `make run`                                       | Run the site playbook                           |
| `ansible-playbook site.yml -K --tags docker`     | Run only tasks tagged `docker`                  |
| `make tags`                                      | List all tags available in the site playbook    |

# Tags

Every role has a group tag. `core`, `snap`, `docker`, `git`, `nodejs`, `sdkman`,
`java` and `bash` can also be run on their own by name. The group and
special-purpose tags are:

| Tag              | Covers                                                          |
|------------------|-----------------------------------------------------------------|
| `system`         | Everything that needs sudo: core packages, snap, docker, apps   |
| `apps`           | Desktop apps (Flameshot, Slack, VLC, JetBrains Toolbox, etc.)   |
| `privacy`        | hblock and its extra domain list                                |
| `user`           | Per-user setup: nvm, SDKMAN, Java and Maven, bash-it            |
| `git-gui`        | git-gui and gitk only                                           |
| `github-ssh`     | Rewrites GitHub HTTPS URLs to SSH (needs SSH keys loaded)       |
| `virtualization` | QEMU/KVM; never runs unless asked for                           |

`make tags` prints the full list.

# Credits

Forked from - https://github.com/bradwilson/ansible-dev-pc

Feel free to fork and customize this repo for your needs

MIT License
