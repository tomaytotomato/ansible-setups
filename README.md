# Dev Setup - Kubuntu 🐧

This repository contains scripts, configs and Ansible that I use to setup my development environment and media servers.

Designed for Kubuntu 25.04+ but should work on regular Ubuntu too.

## Playbooks

### 1. Development Workstation (`site.yml`)

Tools I use:
- Java and Maven (provisioned with SDKman) ♨️
- Docker 🐋
- Node
- SDKMan
- LinuxBrew 🍺
- Bash (with BashIT plugin)

### 2. Media Server (`media-server.yml`)

Setup for home media servers:
- **Jellyfin** with GPU acceleration (auto-detects Intel/NVIDIA/AMD)
- **Automation**: Sonarr, Radarr, Prowlarr, Bazarr, qBittorrent, Jellyseerr
- **Security**: fail2ban, UFW firewall
- **System**: 8GB swap, Docker

All media apps run in Docker. Jellyfin installed natively for better GPU support.

---

## Quick Start

### Development Workstation

```shell
./pre-setup.sh                    # Bootstrap Ansible
source ~/.venvs/ansible/bin/activate
ansible-playbook site.yml -K      # Run everything
```

### Media Server

1. Add your server to `inventory/hosts`:
```ini
[media_servers]
myserver ansible_host=192.168.1.100 ansible_user=username ansible_python_interpreter=/usr/bin/python3
```

2. Configure variables in `inventory/group_vars/media_servers.yml`:
```yaml
media_base_path: /mnt/media       # Or ~/media
server_timezone: Europe/London
qbittorrent_webui_password: changeme  # Change this!
```

3. Run the playbook:
```shell
source ~/.venvs/ansible/bin/activate
make media-run                    # Or: ansible-playbook media-server.yml
```

4. Access your services:
- Jellyfin: http://your-server:8096
- Sonarr: http://your-server:8989
- Radarr: http://your-server:7878
- Prowlarr: http://your-server:9696
- qBittorrent: http://your-server:8080
- Bazarr: http://your-server:6767
- Jellyseerr: http://your-server:5055

---

| Distro  | Version(s) | CPU                | SKU                                        |
|---------|------------|--------------------|--------------------------------------------|
| Kubuntu | 25.04      | Intel/ARM (64-bit) | [Desktop](https://kubuntu.org/getkubuntu/) |

The structure of the files are like so:

  - main.yml
    - core.yml
    - tool a.yml, b.yml, c.yml etc.
    - final tasks : java.yml etc.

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

## Development Workstation

| Command                                          | What it does                                    |
|--------------------------------------------------|-------------------------------------------------|
| `make lint`                                      | Run yamllint and ansible-lint inside the venv   |
| `make check`                                     | Dry-run the site playbook (`--check --diff`)    |
| `make run`                                       | Run the site playbook                           |
| `ansible-playbook site.yml -K --tags docker`     | Run only tasks tagged `docker`                  |
| `make tags`                                      | List all tags available in the site playbook    |

## Media Server

| Command                                          | What it does                                    |
|--------------------------------------------------|-------------------------------------------------|
| `make media-check`                               | Dry-run media-server playbook                   |
| `make media-run`                                 | Run the full media server setup                 |
| `make media-system`                              | Run only system setup (swap, docker)            |
| `make media-stack`                               | Run only media automation (Sonarr, Radarr)      |
| `make media-privacy`                             | Run only privacy/security tools                 |
| `make media-tags`                                | List all available tags                         |

# Tags

`#java` `#bash` `#kubuntu` `#docker` `#maven` `#git` `#bash-it` `#sdkman` `#linuxbrew` `#ansible`

# Credits

Forked from - https://github.com/bradwilson/ansible-dev-pc

Feel free to fork and customize this repo for your needs

MIT License
