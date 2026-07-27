# protonvpn

Installs the official Proton VPN CLI (`proton-vpn-cli`) from Proton's APT repo
and works around a headache specific to Kubuntu / KDE Plasma boxes accessed
over SSH.

## The problem this role solves

Proton's CLI stores its auth token via the freedesktop Secret Service D-Bus
API (`org.freedesktop.secrets`). On a fresh KDE Plasma install that bus name
is grabbed by **ksecretd** (from the `kwallet6` package), which requires a
graphical dialog to create its default wallet on first use. Over SSH there is
no display, no dialog, and `protonvpn signin` therefore hangs forever with no
output.

This role:

1. Installs `proton-vpn-cli` **and all the connection backend packages**
   from the Proton APT repo (`python3-proton-vpn-network-manager*`,
   `*-killswitch-*`, `*-connection`, etc). On Ubuntu 26.04 these are not
   pulled in by `proton-vpn-cli`'s Depends: automatically -- installing
   only `proton-vpn-cli` gives you a CLI that logs in fine but fails
   `connect` with a swallowed "An unexpected error occurred".
2. Installs a **polkit rule** granting the `netdev` group full
   NetworkManager access regardless of session locality, and adds the
   invoking user to `netdev`. Without this, `protonvpn connect` over
   SSH fails with `nm-settings-error-quark: Insufficient privileges`
   when the WireGuard kill-switch tries to create its NM connection
   (the default polkit rule requires `subject.local && subject.active`,
   which SSH sessions don't satisfy).
3. `dpkg-divert`s `/usr/share/dbus-1/services/org.kde.secretservicecompat.service`
   so that ksecretd stops hijacking `org.freedesktop.secrets`. The name then
   falls through to its official owner, `gnome-keyring-daemon`, which
   supports headless initialisation. Native KDE apps that talk to
   `org.kde.kwalletd6` directly are unaffected.
4. Adds `pam_gnome_keyring.so` to `/etc/pam.d/sshd` so that password-based
   SSH logins unlock the gnome-keyring automatically.
5. Deploys `~/bin/pvpn`, a wrapper that spawns a private D-Bus session with
   its own gnome-keyring-daemon (unlocked non-interactively from
   `~/.config/pvpn/keyring.pass`), then execs `protonvpn` via `sg netdev -c`
   so the process has the `netdev` group active even in login shells that
   haven't picked it up yet.

## Usage

Add to `site.yml`:

```yaml
    - { role: protonvpn, tags: [system, apps, vpn] }
```

### Setting the keyring password

The `pvpn` wrapper reads the keyring password from
`~/.config/pvpn/keyring.pass`. This encrypts the on-disk keyring file at
`~/.local/share/keyrings/login.keyring` and is completely separate from your
Proton account credentials.

Two options:

**A. Managed by Ansible (recommended for reproducible rebuilds):**

Create `inventory/group_vars/all/vault.yml` (encrypt with `ansible-vault`):

```yaml
protonvpn_keyring_password: "somethingLongAndUnique"
```

Run the play with `--ask-vault-pass` or a vault password file.

**B. Set manually, once, per machine:**

Leave `protonvpn_keyring_password` empty and after the play finishes run:

```bash
umask 077
read -rsp 'Choose keyring password: ' KRPASS && echo
printf '%s' "$KRPASS" > ~/.config/pvpn/keyring.pass
unset KRPASS
```

### Signing in and connecting

After the role has run and the keyring password file exists:

```bash
pvpn signin your.email@example.com   # once, prompts for Proton password + 2FA
pvpn connect --country NL --p2p       # Netherlands, P2P-optimised server
pvpn status
pvpn disconnect
```

Suggested defaults for a torrent-friendly setup:

```bash
pvpn config set kill-switch standard         # block traffic if VPN drops
pvpn config set port-forwarding on           # required for good seeding
pvpn config set netshield malware-ads-trackers
```

Proton's CLI has no persistent "default country" setting, so pass
`--country NL --p2p` on every `connect` (or add a shell alias).

## Bumping the release version

When Proton publishes a new stable release deb:

1. Check <https://repo.protonvpn.com/debian/dists/stable/main/binary-all/>
   for the new filename.
2. Grab the sha256 from
   <https://protonvpn.com/support/cli-debian-ubuntu>.
3. Update `protonvpn_release_deb_version` and `protonvpn_release_deb_sha256`
   in `defaults/main.yml`.

## Uninstall

```bash
sudo apt autoremove proton-vpn-cli
sudo apt purge protonvpn-stable-release
sudo dpkg-divert --remove --rename /usr/share/dbus-1/services/org.kde.secretservicecompat.service
sudo rm -f /etc/polkit-1/rules.d/50-protonvpn-nm.rules
sudo systemctl reload polkit
rm -f ~/bin/pvpn ~/.config/pvpn/keyring.pass
```

If the kill switch was active, remove leftover NetworkManager connections:

```bash
nmcli connection show --active | grep '^pvpn-' | awk '{print $1}' \
  | xargs -r -n1 nmcli connection delete
```
