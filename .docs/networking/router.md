# Router

The home router exposes the required ports, and sends web traffic to the homelab so that Caddy can receive it.

To configure the router, access http://10.100.102.1/ on a device in the home LAN and log into the admin account (credentials stored in Vaultwarden). The configurations that were set up are described here:

## Port forwarding

To be able to access the router from the internet, these ports are published via port forwarding:

| Port | Protocol | Used for                                       |
| ---- | -------- | ---------------------------------------------- |
| 80   | TCP      | HTTP, and the certificate checks Caddy does    |
| 443  | TCP      | HTTPS                                          |
| 443  | UDP      | HTTP/3                                         |
| 25565 | TCP     | Minecraft server, see [Minecraft](../services/minecraft.md) |

Ports 80 and 443 are the ones Caddy publishes, see [Reverse proxy](reverse-proxy.md#how-caddy-is-deployed). The Minecraft port goes straight to the `minecraft` container, since Caddy and Cloudflare can't carry raw TCP.

!!! warning "Don't forward other ports"
    Immich also publishes port 2283 directly on the homelab, without HTTPS. This is on purpose, so that large uploads on the home network can bypass Cloudflare, see [Immich](../services/immich.md). It is only meant for the local network, so don't forward it on the router. Everything from outside goes through Caddy, except for Minecraft.

## Fixed address

The homelab has a reserved local IP address, so that DHCP doesn't change its address every so often:

| Hostname          | IP address      | MAC Address         |
| ----------------- | --------------- | ------------------- |
| `itayvak-homelab` | `10.100.102.5`  | `50:9a:4c:2b:2a:90` |

Things that depend on this address:

- The [port forwarding](#port-forwarding) rules send traffic to it, so they stop working if the address changes. This includes public Minecraft access at `minecraft.itayvak.com`.
- The direct Immich address on the home network, `http://10.100.102.5:2283`, see [Immich](../services/immich.md).
- The hosts-file line for pushing big images to the registry from home, see [Container registry](../services/registry.md#big-pushes-and-cloudflare).

The Tailscale address (`100.73.163.72`) doesn't depend on the router, so Tailscale access like [Minecraft at `mc.itayvak.com`](../services/minecraft.md#tailscale-access) and the [registry's CI pushes](../services/registry.md#pushing-from-woodpecker-ci) keep working if it changes.

!!! note
    If the network card or the whole machine is replaced, the MAC address changes, and the lease has to be updated with the new one. Otherwise the homelab gets a different address and the port forwarding breaks.