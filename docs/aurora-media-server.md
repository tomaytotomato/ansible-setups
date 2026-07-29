# aurora — media server resume doc

Last updated by pi session on 2026-07-29 (Step E automation pass).

**Session-specific resume doc for the token issue that hit at end of
today's session**: `~/aurora-step-e-log/RESUME.md`

Purpose: pick up where we left off. This doc captures the decisions
we've made, the current live state, and the exact things left to do.
If you (or another pi session) reads this cold, you should have
everything you need to carry on without re-litigating choices.

---

## 1. Ethos and scope

- **Aurora** (Dell OptiPlex, Intel i5-6500T + Intel HD 530, 16 GB DDR4,
  465 GB SSD, Kubuntu 26.04) is a **hobby media server** on the LAN.
- Goal: replace Netflix / Prime / Hulu / Disney with a household-friendly
  self-hosted setup. "Sail the seven seas safely."
- Bruce is a senior engineer, comfortable with a terminal; don't spell
  everything out. Confirm anything destructive; non-destructive is
  pre-approved.
- Aurora is on LAN `192.168.0.0/24`, aurora itself is `192.168.0.110`.
- No WAN exposure of any service. LAN-only. Tailscale/remote is a
  future concern.

## 2. Architecture we landed on

Two parallel tracks sharing one Real-Debrid subscription:

```
                    Real-Debrid (~£3/mo)
                          │
             ┌────────────┴─────────────┐
             │                          │
    STREAMING TRACK                RETAINED LIBRARY TRACK
    (household, casual)            (curated, shows I follow)

    Stremio + Torrentio            Prowlarr → Sonarr / Radarr
       on LG TV / phones                    │
             │                              ▼
             ▼                          RDTClient
    Instant HTTPS stream                    │
    from RD (nothing saved)                 ▼
                                       RD serves cached torrent
                                            │
                                            ▼
                                       Downloaded to
                                       /home/bruce/media/{tv,movies}
                                            │
                                            ▼
                                       Retained on disk;
                                       future backup target
```

- Casual "what's on tonight?" → Stremio+RD, transient.
- Shows/movies worth keeping → arr stack pulls from RD to disk.
- **No Jellyfin.** Stremio has profiles / kids features. Retained files
  live on disk purely as backup + future access via Stremio Local Files
  addon or a fallback player.
- **No Usenet.** RD replaces qBit + SAB entirely. RD's fat pipes serve
  cached torrents as HTTPS.

## 3. Current live state on aurora

### Networking / VPN

- **Proton VPN CLI** (`proton-vpn-cli`, host-native — NOT gluetun) with
  `pvpn` wrapper at `~/bin/pvpn` that handles the KDE ksecretd /
  gnome-keyring / polkit / netdev-group workarounds for headless SSH.
- **Keyring password** at `~/.config/pvpn/keyring.pass` (mode 0600).
- **pvpn-autoconnect.service** enabled, boots the tunnel and stays up.
- **docker.service** has a drop-in requiring `pvpn-autoconnect.service`,
  so docker refuses to start unless VPN is up. Fail-closed substitute
  for the CLI's missing `permanent` kill-switch mode.
- **Runtime config**: `port-forwarding=on`, `netshield=malware-ads-trackers`,
  `kill-switch=standard`. Country: **NL**, `--p2p`.
- Confirmed egress IP `146.70.86.119` (Proton NL, M247 Amsterdam).

### UFW

- **Active**. Single rule: `allow from 192.168.0.0/24`. Default deny
  incoming, allow outgoing, allow routed (so docker's FORWARD chain
  still works).
- Only guards host-native services (SSH, etc.). Docker-published ports
  bypass UFW's INPUT chain via docker's DOCKER-USER / DOCKER chains,
  so containers are locked down instead by binding to `192.168.0.110`
  (LAN NIC) in the compose file.

### Docker stack (in `~/docker-apps/docker-compose.yml`)

Currently running, all bound to `192.168.0.110` only:

| Service      | Port | Container image                              | Purpose                          |
|--------------|------|----------------------------------------------|----------------------------------|
| Homepage     | 80   | `ghcr.io/gethomepage/homepage:latest`        | LAN dashboard front door         |
| Prowlarr     | 9696 | `lscr.io/linuxserver/prowlarr:latest`        | Indexer aggregator               |
| Sonarr       | 8989 | `lscr.io/linuxserver/sonarr:latest`          | TV automation                    |
| Radarr       | 7878 | `lscr.io/linuxserver/radarr:latest`          | Movie automation                 |
| Bazarr       | 6767 | `lscr.io/linuxserver/bazarr:latest`          | Subtitle automation              |
| RDTClient    | 6500 | `rogerfar/rdtclient:latest`                  | Real-Debrid download client      |
| FlareSolverr | 8191 | `ghcr.io/flaresolverr/flaresolverr:latest`   | CF-challenge solver (Prowlarr)   |

Homepage is the memorable front door: **http://aurora.local/** — tiles
and widgets for the whole stack. Widgets driven by API keys in
`~/docker-apps/.env` (see below).

### Media directories (all owned by bruce:bruce, PUID/PGID=1000)

- `/home/bruce/media/downloads/` — landing zone for RDTClient
- `/home/bruce/media/tv/` — Sonarr's library root
- `/home/bruce/media/movies/` — Radarr's library root

### Storage

- Single 465 GB SSD (`/dev/sda1`, ext4). ~24 GB used. Plenty for now.
- No separate media disk. Storage growth plan deferred (see §7).

### What's been removed

- qBittorrent, SABnzbd, Jellyseerr containers (compose entries deleted,
  config dirs on disk kept behind `.gitignore` in case of re-enable).
- Jellyfin native package (`apt purge`'d, service disabled).
- No Usenet provider signed up (Eweka signup was drafted, then cancelled
  in favour of RD-only architecture).

## 4. What's committed where

- `~/apps/dev-setup/` (repo `tomaytotomato/ansible-setups`, branch
  `feature/media-server`):
    - `roles/protonvpn/` — headless-friendly proton-vpn-cli role incl.
      pvpn wrapper, polkit rule, ksecretd divert, systemd autoconnect
      unit template, docker gate drop-in.
    - `roles/ufw-media/` — corrected LAN-only host policy with docker
      caveats documented.
    - `roles/enpass/` — workstation-only opt-in guard
      (`enpass_enabled` defaults to false; set true only in
      `inventory/group_vars/local.yml`).
    - `site.yml` — the Kubuntu dev-box playbook that aurora was built
      from. Does not currently include ufw-media or a media-docker-stack
      role; those are hand-managed.
    - `media-server.yml` — separate playbook targeting
      `hosts: media_servers` (aurora IS in that inventory group; enpass
      is NOT in this playbook, only in site.yml).
    - Recent commits:
        - `2874ea5  enpass: guard as workstation-only (opt-in via enpass_enabled)`
- `~/docker-apps/` (local git repo, no remote):
    - `docker-compose.yml` — the current RD+Stremio-era stack, now
      including homepage and flaresolverr.
    - `homepage/config/*.yaml` — versioned dashboard config; secrets
      pulled in from `.env` via `{{HOMEPAGE_VAR_*}}` substitution.
    - `.env` — gitignored; holds all arr-stack API keys, RDTClient
      admin creds, and `REAL_DEBRID_API_TOKEN` slot (currently unused
      but reserved).
    - `.env.example` — committed template.
    - `.gitignore` — excludes all container `/config` bind-mount dirs
      except `homepage/config/`.
    - Recent commits:
        - `293a6d8  compose: add flaresolverr for Prowlarr CF-challenge bypass`
        - `6d3c3b9  homepage: switch to env-var driven config, commit YAMLs`
        - `f01d640  homepage: fix docker socket access, disk widget target, and widget refs`
        - `240adf0  compose: add homepage as the LAN front door`

## 5. Credentials to establish (Bruce, tonight-ish)

Each of these should land in the password manager (enpass is installed
via Ansible role).

| Credential                 | Where to get it                            | Where it's used                 |
|----------------------------|--------------------------------------------|---------------------------------|
| Real-Debrid account        | https://real-debrid.com/register           | RDTClient, Stremio (via Torrentio) |
| Real-Debrid API token      | RD → My Account → API                      | RDTClient Settings, Torrentio configure |
| Stremio account            | https://stremio.com/register               | Every Stremio client            |
| RDTClient admin (local)    | Set on first WebUI visit                   | Sonarr/Radarr download client config |
| Prowlarr API key           | Prowlarr → Settings → General → API Key    | Sonarr/Radarr indexer sync      |
| Sonarr API key             | Sonarr → Settings → General → API Key      | Bazarr, Prowlarr                |
| Radarr API key             | Radarr → Settings → General → API Key      | Bazarr, Prowlarr                |

## 6. Immediate to-do (in order)

Steps A–D were completed 2026-07-29 morning/afternoon. Step E was
driven via API automation later that day. Currently blocked on Step
F by a Real-Debrid token invalidation — see
`~/aurora-step-e-log/RESUME.md` for the exact 30-second fix.

### Step A — Real-Debrid signup ✅ (2026-07-29)
- Account: `sellumbellum` (`to***@proton.me`)
- Type: premium, ~89 days remaining, expires 2026-10-26

### Step B — Wire RDTClient to RD ✅ (2026-07-29)
- Provider = RealDebrid, API key set, MappedPath = `/downloads`

### Step C — Stremio on LG TV ✅ (2026-07-29)
- Stremio account created, Torrentio installed with RD token, works on
  the LG TV. Streaming track proven household-usable.

### Step D — First-hand streaming test ✅ (2026-07-29)
- Shōgun (2024) plays via Stremio + Torrentio + RD on the TV.

### Step E — Prowlarr + Sonarr + Radarr + RDTClient wiring ✅ (2026-07-29)

Driven entirely via API by scripts under `~/aurora-step-e-log/`.
All scripts are idempotent and safe to re-run.

- **FlareSolverr** container added (compose commit `293a6d8`).
- **Prowlarr**: tag `cf`, FlareSolverr proxy, five indexers (1337x,
  EZTV, LimeTorrents, TPB, YTS — first three tagged cf).
  TorrentGalaxy is gone from Prowlarr's schema (site died 2024);
  LimeTorrents fills the general-purpose slot instead.
- **Prowlarr Applications**: Sonarr and Radarr both fullSync-linked
  via internal container URLs.
- **Sonarr**: root folder `/tv`, hardlinks on, RDTClient (qBittorrent
  API) download client with category `sonarr`. Test passes. 4 indexers
  synced in from Prowlarr.
- **Radarr**: root folder `/movies`, hardlinks on, RDTClient with
  category `radarr`. Test passes. 3 indexers synced.
- **Bazarr**: wired to both Sonarr and Radarr (`use_sonarr=True`,
  `use_radarr=True`, both API keys stored, hostnames `sonarr`/`radarr`).
  Providers: `podnapisi`, `yifysubtitles` (anonymous). English enabled.
  Known cosmetic issue: providers list reads back as a nested list;
  fix via Web UI later.

### Step F — End-to-end test: Shōgun retention ⚠ (blocked by RD token)

- Shōgun (2024, tvdbId 392573) added to Sonarr, HD-1080p profile,
  path `/tv/Shōgun`, all episodes monitored.
- Auto-search fanned out; found 53 initial releases; RDTClient
  forwarded 20+ magnets to RD. **All rejected with `bad_token`.**
- The pattern that tripped RD's fraud detection: aurora hitting RD
  from Proton NL M247 IP + your laptop + LG TV hitting RD from UK
  Virgin Media, then a burst of 20 addMagnet calls from aurora in a
  few seconds. Not an account ban — just a token revocation.
- On my end I paused Shōgun (unmonitored), drained the Sonarr queue,
  killed the background poll. RDTClient has 5 dead "Bad token" rows
  that can be one-click-deleted in the UI once you're back.
- **Fix when back** (30 seconds):
  1. https://real-debrid.com/apitoken → Reset → copy new token
  2. RDTClient (http://aurora.local:6500) → Settings → Provider →
     paste new token → Save
  3. Add to `~/docker-apps/.env`: `REAL_DEBRID_API_TOKEN=<new>`
  4. Sonarr (http://aurora.local:8989) → Shōgun → Monitored back on
     → click S01E01 → Automatic Search
  5. Also re-configure Torrentio on the TV/laptop with the new token,
     otherwise Stremio streaming will also fail.

## 7. Deferred / future work

Roughly in priority order:

- **Move the media stack under Ansible.** Currently `~/docker-apps/`
  is hand-managed. Bring under `roles/media-docker-stack` in dev-setup
  repo, run via `media-server.yml`.
- **Backups.** `~/media/{tv,movies}` to USB drive via restic or borg.
  Weekly, encrypted, snapshot-based. Simple systemd timer.
- **Storage expansion.** 465 GB SSD will fill. Options:
    - Add second internal drive (case is a Dell OptiPlex — check if MT
      or SFF for bay availability).
    - Buy a NAS: **UGREEN DXP4800** (or DXP4800 Plus if 10GbE headroom
      matters) is the current front-runner. Ranked options in earlier
      chat. NAS would migrate to hosting the whole stack including
      RDTClient; aurora becomes redundant for media.
- **Stremio Local Files addon.** Once the retained library grows, expose
  it inside Stremio so TVs can browse it in the same UI. Needs Stremio
  desktop to configure; syncs to TV via Stremio account.
- **Pi-hole.** Deploy as container on aurora, flip router DHCP to point
  DNS at aurora. Complements Netshield.
- **Tailscale.** For remote access — Stremio then works from anywhere
  and family members can be added to the tailnet.
- **Container hardening.** Currently everything root, all caps, R/W FS,
  `:latest` tags. Pin tags, drop caps, read-only where possible.
- **fail2ban jails** for the arr-stack WebUIs (currently only sshd).

## 8. Reference — quick commands

Assuming SSH'd into aurora as bruce:

```bash
# VPN status
pvpn status
sudo systemctl status pvpn-autoconnect.service

# Stack up / down / logs
cd ~/docker-apps
docker compose ps
docker compose logs -f rdtclient       # or any service
docker compose restart rdtclient
docker compose down; docker compose up -d

# Leak test (should all show Proton NL IP)
for c in sonarr radarr prowlarr bazarr rdtclient; do
    echo -n "$c: "
    docker exec "$c" wget -qO- --timeout=5 https://ipinfo.io/ip || echo "-"
done

# UFW
sudo ufw status verbose

# Free space
df -h /home
```

## 9. Costs summary

- Real-Debrid: ~£3/mo (~£35/yr) — trial with 30-day top-up first.
- Everything else: free.
- Vs current Netflix + Prime + Disney+: ~£30-40/mo replaced.

## 10. Where things live

- Compose file: `~/docker-apps/docker-compose.yml`
- Ansible dev-setup: `~/apps/dev-setup/`  (branch `feature/media-server`)
- pvpn wrapper: `~/bin/pvpn`
- pvpn keyring password: `~/.config/pvpn/keyring.pass`
- systemd units (aurora):
    - `/etc/systemd/system/pvpn-autoconnect.service`
    - `/etc/systemd/system/docker.service.d/10-require-pvpn.conf`
- UFW rules: `sudo ufw status`  (single rule at time of writing)
- Media library targets:
    - `/home/bruce/media/downloads/` (RDTClient landing)
    - `/home/bruce/media/tv/` (Sonarr root)
    - `/home/bruce/media/movies/` (Radarr root)

---

Resume by opening this doc and jumping to §6 (immediate to-do).
