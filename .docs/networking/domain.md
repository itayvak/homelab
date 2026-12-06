# Domain

All services are served under subdomains of `itayvak.com`, and the domain's DNS is managed in Cloudflare.

My Cloudflare configuration has these records:

| Name                    | Type | Content                        | Proxy status | TTL  |
| ----------------------- | ---- | ------------------------------ | ------------ | ---- |
| `*.itayvak.com`         | A    | The home's public IP address   | Proxied      | Auto |
| `minecraft.itayvak.com` | A    | The home's public IP address   | DNS only     | Auto |
| `mc.itayvak.com`        | A    | The homelab's Tailscale IP     | DNS only     | Auto |

The two Minecraft records override the wildcard, because the Cloudflare proxy can't carry Minecraft's raw TCP traffic, see [Minecraft](../services/minecraft.md).

The bare domain has no record. A wildcard only matches subdomains, so `itayvak.com` itself does not open anything. Only names like `photos.itayvak.com` work.

Because of the wildcard record, a new web subdomain needs no DNS change. It only needs adding a route in the reverse proxy. See [how to add a new route here.](reverse-proxy.md#adding-a-new-service)

## DDNS

My ISP can and does change my home IP address from time to time, so I have a Dynamic DNS service running to automatically change the IP if needed.

The compose file in `/apps/deploy/ddns` runs two containers, both authenticating to Cloudflare with the API key stored in `/apps/deploy/ddns/.env`:

- `ddns` updates the wildcard record (`*.itayvak.com`), so every subdomain points to the homelab. It uses the Cloudflare proxy (`PROXIED=true`), so traffic goes through Cloudflare instead of straight to my IP.
- `ddns-minecraft` updates `minecraft.itayvak.com`. It is DNS-only (`PROXIED=false`), so that record exposes my IP, see [Minecraft](../services/minecraft.md#public-access).

## Effects of the Cloudflare proxy

- My home IP address is not exposed in DNS, except through `minecraft.itayvak.com`, which isn't proxied.
- Cloudflare applies its own limits to traffic that goes through it. For example, it limits the size of uploads, which matters for Immich (see [Immich](../services/immich.md)) and for pushing big images to the [container registry](../services/registry.md#big-pushes-and-cloudflare).

## Cloudflare encryption mode

The SSL/TLS encryption mode is set to **Full**, in the Cloudflare dashboard under SSL/TLS. It decides how the connection between Cloudflare and the homelab is secured:

- Traffic is encrypted between the visitor and Cloudflare, and again between Cloudflare and Caddy.
- Cloudflare does not check Caddy's certificate in this mode, it accepts any certificate, including a self-signed one.
