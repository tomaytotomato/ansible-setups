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
normal run skips it; add `--tags virtualization` to include it. The `hermes`
role ([Hermes Agent](https://github.com/NousResearch/hermes-agent)) works the
same way; see [Hermes Agent](#hermes-agent-optional) below.

**Note** some programs are installed using snap.

Text shell customization assumes you're using bash.

## Bash prompt and aliases

The `bash` role installs [bash-it](https://github.com/bash-it/bash-it) with the
`lambda` theme (change `theme` in `roles/bash/defaults/main.yml`), plus:

- bash-it alias packs: general, vim, git, maven, docker(-compose), curl, npm, apt, systemd.
- `roles/bash/files/custom.aliases.bash` → extra Maven (`mcv`, `mcist`, `mdu`,
  `mw`, `mtest`, ...), git (`glg`, `gundo`, `gamend`, `gsync`, `gbclean`, ...)
  and general (`reload`, `path`, `ports`, `duh`, ...) aliases.
- `roles/bash/files/lambda-prompt.bash` → makes lambda's `took Nms` show real
  command duration and coexist with bash-it's prompt hooks.

The git role's bash-git-prompt is off by default (`git_bash_git_prompt: false`)
because it conflicts with the bash-it theme; set it to `true` to use it instead.

```shell
ansible-playbook site.yml -K --tags bash   # re-apply prompt and aliases
alias | less                               # list everything available
```

GUI shell customization assumes you're using KDE on desktop Linux.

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

## Hermes Agent (optional)

[Hermes Agent](https://github.com/NousResearch/hermes-agent) is an open-source
AI agent from Nous Research that runs on the machine itself. The role installs
it for your user under `~/.hermes`, nothing more:

```shell
ansible-playbook site.yml -K --tags hermes
```

What the role does and does not do:

- Installs the release pinned in `roles/hermes/defaults/main.yml`, from an
  installer script checked against a sha256 (no `curl | bash` from `main`).
- Skips the Chromium browser and the computer-use driver. Add them later with
  `hermes pm install chromium` or `hermes pm install cua-driver`, or set
  `hermes_install_browser` / `hermes_install_computer_use` to `true`.
- Keeps telemetry off and stops Hermes borrowing the Claude Code and Codex CLI
  logins (their refresh tokens are single-use, so two programs on one login
  can log each other out). Each run puts these back if they have changed.
- Installs once. After that, `hermes update` handles upgrades; moving the pin
  only changes what a fresh machine gets.
- Does not choose a model provider or set up the messaging gateway, because
  both need credentials and accounts. Do those by hand:

  ```shell
  hermes setup            # or: hermes model
  hermes gateway setup    # only if you want Telegram, Slack and so on
  ```

CI does not converge this role; it is covered by lint only.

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
| `hermes`         | Hermes Agent for your user; never runs unless asked for         |

`make tags` prints the full list.

# Credits

Forked from - https://github.com/bradwilson/ansible-dev-pc

Feel free to fork and customize this repo for your needs

MIT License
