# Minecraft

The Minecraft 1.6.4 server (`/apps/deploy/minecraft`, the `minecraft` container) speaks raw TCP on port 25565. The Cloudflare proxy only carries web traffic, so it can't go through Cloudflare or Caddy. Instead it is only reachable over the tailnet, see [Remote access](../networking/remote-access.md):

- The container publishes port `25565` on the homelab, and the port is **not** forwarded on the router, see [Router](../networking/router.md#port-forwarding). That makes it reachable from tailnet devices and from the home LAN, but not from the internet.
- `mc.itayvak.com` has its own DNS-only (not proxied) A record in Cloudflare, pointing to the homelab's Tailscale IP `100.73.163.72`. It overrides the proxied wildcard. The address is only usable on the tailnet, so publishing it in DNS exposes nothing. DDNS doesn't touch this record, since the Tailscale IP doesn't change.
- Players connect to `mc.itayvak.com` (or `itayvak-homelab`) from a device that's on Tailscale. A friend needs to join the tailnet, or have the homelab [shared with them](https://tailscale.com/kb/1084/sharing).
- Only whitelisted usernames can join (`online-mode` is on, so names are checked against Mojang accounts). The list is in `WHITELIST` in the compose file, and can also be changed live:

```bash
docker exec minecraft rcon-cli whitelist add <NAME>
docker exec minecraft rcon-cli op <NAME>
```

The world and server files are in `/apps/data/minecraft`. They are not backed up.
