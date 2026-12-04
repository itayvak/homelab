# Immich

`photos.itayvak.com` is [Immich](https://immich.app/), my photo library and Google Photos replacement. Its backups are described in [Immich backups](../backups/backups-immich.md).

## Addresses

Immich is reachable in two ways:

| Address                                              | Path                                             | Use                              |
| ---------------------------------------------------- | ------------------------------------------------ | -------------------------------- |
| `https://photos.itayvak.com`                         | Cloudflare, then Caddy                           | From anywhere                    |
| `http://10.100.102.5:2283`                           | Directly to the `immich_server` container        | On the home network, large uploads |

Traffic through Cloudflare has an upload size limit that I can't change, so large photo and video uploads through the domain can fail. On the home network I use the direct address instead. Immich publishes port 2283 on the homelab for this, and it bypasses both Cloudflare and Caddy. That means no HTTPS on this address, so it is only for the local network and must not be forwarded on the router, see [Router](../networking/router.md).

The [Caddyfile route](../networking/reverse-proxy.md#routes) for Immich is a plain reverse proxy, with no special upload settings. Settings such as a larger request size or longer timeouts would not help, because the limit is on Cloudflare's side, and traffic through the domain always passes through Cloudflare first.

