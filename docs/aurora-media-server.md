# aurora — media server resume doc

Last updated by pi session on 2026-07-28.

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

| Service   | Port | Container image                              | Purpose                          |
|-----------|------|----------------------------------------------|----------------------------------|
| Prowlarr  | 9696 | `lscr.io/linuxserver/prowlarr:latest`        | Indexer aggregator               |
| Sonarr    | 8989 | `lscr.io/linuxserver/sonarr:latest`          | TV automation                    |
| Radarr    | 7878 | `lscr.io/linuxserver/radarr:latest`          | Movie automation                 |
| Bazarr    | 6767 | `lscr.io/linuxserver/bazarr:latest`          | Subtitle automation              |
| RDTClient | 6500 | `rogerfar/rdtclient:latest`                  | Real-Debrid download client      |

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

- `~/apps/dev-setup/` (repo `tomaytotomato/dev-setup`, branch
  `feature/media-server`):
    - `roles/protonvpn/` — headless-friendly proton-vpn-cli role incl.
      pvpn wrapper, polkit rule, ksecretd divert, systemd autoconnect
      unit template, docker gate drop-in.
    - `roles/ufw-media/` — corrected LAN-only host policy with docker
      caveats documented.
    - `site.yml` — the Kubuntu dev-box playbook that aurora was built
      from. Does not currently include ufw-media or a media-docker-stack
      role; those are hand-managed.
    - `media-server.yml` — separate playbook targeting
      `hosts: media_servers` (aurora not in that inventory group).
- `~/docker-apps/` (local git repo, no remote):
    - `docker-compose.yml` — the current RD+Stremio-era stack.
    - `.gitignore` — excludes all `/config` bind-mount dirs.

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

### Step A — Real-Debrid signup (Bruce, ~10 min)

1. Register at https://real-debrid.com, enable 2FA.
2. Buy 30 days (€4) as a trial.
3. Grab API token from *My Account → API*; save to password manager.

### Step B — Wire RDTClient to RD (Bruce, ~5 min, driven from browser)

1. Open http://192.168.0.110:6500.
2. Create the local admin login (this is only for the RDTClient WebUI,
   unrelated to RD account); save to password manager.
3. Settings → **Provider** tab → select `RealDebrid` → paste RD API token → save.
4. Settings → **Download Client** tab:
   - Download path: `/data/downloads`
   - Mapped path: `/downloads` (so Sonarr's view matches; critical for hardlink imports)
5. Confirm green tick on the RD connection.

### Step C — Stremio on the LG TV (Bruce, ~10 min)

Do the account and Torrentio setup on the laptop first (easier typing),
then sign into the same account on the TV:

1. Laptop: https://stremio.com/register → account created.
2. Laptop: https://torrentio.strem.fun/configure — pick qualities
   (720p/1080p/2160p), paste RD API token, click Install → open in
   Stremio when prompted, confirm.
3. LG TV → Content Store → search "Stremio" (may need Entertainment
   category) → install → launch → sign in with the Stremio account.
4. Verify a stream search shows `[RD+]` green tags on results.

### Step D — First-hand test: watch Shogun via Stremio+RD

On LG TV, search "Shogun" or "Shōgun", pick the 2024 FX series,
play S01E01 via a `[RD+] 1080p` stream. Should start in ~5 sec.

### Step E — Prowlarr + Sonarr + Radarr + RDTClient wiring (with pi help)

This is a UI click-fest across 4 web apps. Do it interactively with pi.
Rough order:

1. **Prowlarr** first-run wizard:
   - Set an admin password.
   - Add public indexers: 1337x, ThePirateBay, YTS, EZTV, TorrentGalaxy.
     Test each — some go stale periodically.
   - Note the Prowlarr API key.
   - Under Settings → Apps: add Sonarr and Radarr entries (URL, API
     keys, sync profile). Prowlarr will auto-push indexers to both.

2. **Sonarr** first-run wizard:
   - Set an admin password.
   - Settings → Media Management → Root Folder = `/tv`.
   - Settings → Download Clients → add `qBittorrent` client:
       - Host: `rdtclient`
       - Port: `6500`
       - Category: `sonarr` (or blank)
       - Credentials: the RDTClient admin from Step B.
   - Verify green tick on the client test.
   - Add "Shogun 2024" as a Series, monitor All Episodes, quality
     profile HD-1080p → confirm episodes appear in the queue.

3. **Radarr** — mirror of Sonarr, but for `/movies` and movie indexers.
   Same download client wiring.

4. **Bazarr** — Settings → Sonarr + Radarr sections → paste URLs + API
   keys. Providers: OpenSubtitles.com (free tier), Subscene, Podnapisi.
   Language: English.

### Step F — Test: Shogun retained locally

After Step E:

1. Sonarr → Series → Shogun → click a monitored episode → search
   automatically.
2. Watch RDTClient's queue at http://192.168.0.110:6500 — should show
   the torrent being fetched from RD.
3. After download, file should appear at
   `/home/bruce/media/tv/Shogun (2024)/Season 01/...` .
4. Play it via Stremio's Local Files addon (needs adding on desktop
   first — will document at that time) or VLC as fallback.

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
