# Remote access

When I'm not home, I connect to the homelab over SSH through [Tailscale](https://tailscale.com/). Tailscale creates a private network (a tailnet) between my devices, so SSH doesn't need to be exposed to the internet.

## How it works

The homelab runs the Tailscale client (`tailscaled`) and is a member of my tailnet, along with the offsite backup server:

| Hostname           | Tailscale IP    | Notes                                                        |
| ------------------ | --------------- | ------------------------------------------------------------- |
| `itayvak-homelab`  | `100.73.163.72` | The main homelab server.                                     |
| `itayvak-backlab`  | `100.127.121.5` | Offsite backup target, see [Backups](../backups/index.md#offsite-backups). |

From any other device on the tailnet (laptop, phone), SSH works the same as on the home network, using the Tailscale name or IP:

```bash
ssh <USER>@itayvak-homelab
```

This is regular OpenSSH on the server. Tailscale SSH is not enabled, so the normal SSH login is used.

## What it doesn't do

- **No router configuration is needed.** Tailscale connects outward, so there is no port forwarding for it, and port 22 is not forwarded, see [Router](router.md#port-forwarding).
- **It is separate from the web traffic.** The services are still reached through Cloudflare and Caddy, see [Networking](index.md). Tailscale is only for administering the server, the offsite backup and the [Minecraft server](#minecraft), see below.

## Offsite backups

The homelab also uses the tailnet to push nightly Borg backups to `itayvak-backlab` over SSH, the same way I SSH in to administer the server. See [Offsite backups](../backups/index.md#offsite-backups) for how that's set up.

## Managing devices

Devices are added and removed in the Tailscale admin console (https://login.tailscale.com/admin/machines). To check the connection from the server:

```bash
tailscale status
```

A device that is lost should be removed from the admin console so it can no longer reach the homelab.

## Minecraft

The Minecraft 1.6.4 server (`/apps/deploy/minecraft`, the `minecraft` container) speaks raw TCP on port 25565. The Cloudflare proxy only carries web traffic, so it can't go through Cloudflare or Caddy. Instead it is only reachable over the tailnet:

- The container publishes port `25565` on the homelab, and the port is **not** forwarded on the router, see [Router](router.md#port-forwarding). That makes it reachable from tailnet devices and from the home LAN, but not from the internet.
- `mc.itayvak.com` has its own DNS-only (not proxied) A record in Cloudflare, pointing to the homelab's Tailscale IP `100.73.163.72`. It overrides the proxied wildcard. The address is only usable on the tailnet, so publishing it in DNS exposes nothing. DDNS doesn't touch this record, since the Tailscale IP doesn't change.
- Players connect to `mc.itayvak.com` (or `itayvak-homelab`) from a device that's on Tailscale. A friend needs to join the tailnet, or have the homelab [shared with them](https://tailscale.com/kb/1084/sharing).
- Only whitelisted usernames can join (`online-mode` is on, so names are checked against Mojang accounts). The list is in `WHITELIST` in the compose file, and can also be changed live:

```bash
docker exec minecraft rcon-cli whitelist add <NAME>
docker exec minecraft rcon-cli op <NAME>
```

The world and server files are in `/apps/data/minecraft`. They are not backed up.
