# Minecraft

The Minecraft 1.6.4 server (`/apps/deploy/minecraft`, the `minecraft` container) speaks raw TCP on port 25565. The Cloudflare proxy only carries web traffic, so it can't go through Cloudflare or Caddy. Instead the container publishes port `25565` directly on the homelab, and it can be reached in two ways:

| Address                    | From              | DNS record                                                       |
| -------------------------- | ----------------- | ---------------------------------------------------------------- |
| `minecraft.itayvak.com`    | The internet      | DNS-only A record to the home's public IP, kept up to date by DDNS |
| `mc.itayvak.com`           | Tailscale only    | DNS-only A record to the homelab's Tailscale IP `100.73.163.72`   |

Both records override the proxied wildcard, see [Domain](../networking/domain.md).

## Public access

- Port `25565` TCP is forwarded on the router to the homelab, see [Router](../networking/router.md#port-forwarding).
- `minecraft.itayvak.com` is updated by the `ddns-minecraft` container (in `/apps/deploy/ddns`), with `PROXIED=false`. It creates the record if it doesn't exist.
- Because the record is not proxied, **it exposes the home's public IP address**. This is the only record that does. So that the web services can't be reached through that IP without Cloudflare, Caddy only accepts connections from Cloudflare, see [Cloudflare only](../networking/reverse-proxy.md#cloudflare-only).

## Container hardening

1.6.4 is from 2013 and gets no security fixes, so the container is locked down in its compose file:

- `user: "1000:1000"`: the server runs as `itayvak` from the start, instead of starting as root and dropping to it (this replaces the image's `UID`/`GID` settings).
- `cap_drop: [ALL]` and `no-new-privileges`: the container has no Linux capabilities and can't gain any.
- `mem_limit: 3g` (2G Java heap plus overhead) and `pids_limit: 512`, so a misbehaving server can't starve the homelab.
- It's on its own `minecraft_default` network, not `homelab`, so it can't reach the other containers by name.

## Tailscale access

`mc.itayvak.com` points to the Tailscale IP, which doesn't change, so DDNS doesn't touch it. It's only usable on the tailnet, see [Remote access](../networking/remote-access.md). It keeps working if the router or the home IP changes.

## Who can join

Only whitelisted usernames can join (`online-mode` is on, so names are checked against Mojang accounts). Since the server is open to the internet, keep both of these on. The list is in `WHITELIST` in the compose file, and can also be changed live:

```bash
docker exec minecraft rcon-cli whitelist add <NAME>
docker exec minecraft rcon-cli op <NAME>
```

RCON is only reachable inside the container, it isn't published.

The world and server files are in `/apps/data/minecraft`. They are not backed up.
