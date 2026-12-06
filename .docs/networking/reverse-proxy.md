# Reverse proxy

I use [Caddy](https://caddyserver.com/) as the reverse proxy. It is the only entry point from the internet: it receives all web traffic, handles HTTPS, and forwards each request to the right container based on the subdomain.

## How Caddy is deployed

Caddy is deployed from `/apps/deploy/caddy`:

| What                | Value                                                           |
| ------------------- | --------------------------------------------------------------- |
| Container           | `caddy`, from the `caddy:latest` image                          |
| Published ports     | `80` (TCP), `443` (TCP), `443` (UDP, for HTTP/3)                |
| Configuration       | `/apps/deploy/caddy/config/Caddyfile`, mounted at `/etc/caddy`  |
| Data                | `/apps/data/caddy`, mounted at `/data`                          |
| Docker network      | `homelab`                                                       |

The `/apps/data/caddy` directory holds the TLS certificates and their private keys, so it is only readable by root. It is not part of any backup, because Caddy gets new certificates automatically if it is lost.

## The `homelab` Docker network

Caddy reaches the other containers through the external Docker network `homelab`. Every service that Caddy serves joins this network, and Caddy connects to it by **container name** and the port the app listens on inside the container, for example `siyuan:6806`. The network is not tied to a compose project, so it is created once by hand:

```bash
docker network create homelab
```

Since the containers are only reachable through this network, they do not need to publish any ports on the host.

## Routes

These are the routes in the Caddyfile:

| Subdomain                | Container and port  | Notes                                |
| ------------------------ | ------------------- | ------------------------------------ |
| `photos.itayvak.com`     | `immich_server:2283` | See [Immich](../services/immich.md)  |
| `passwords.itayvak.com`  | `vaultwarden:80`    |                                      |
| `notes.itayvak.com`      | `siyuan:6806`       |                                      |
| `boards.itayvak.com`     | `planka:1337`       |                                      |
| `docs.itayvak.com`       | `mkdocs:80`         |                                      |
| `monitoring.itayvak.com` | `beszel:8090`       |                                      |
| `secret.itayvak.com`     | `youaregay:80`      | A joke website                       |
| `albums.itayvak.com`     | `album-player:80`   | Static Spotify album picker page     |
| `auth.itayvak.com`       | `tinyauth:3000`     | See [TinyAuth](../services/tinyauth.md) |
| `timelapse.itayvak.com`  | `selfie-timelapse:5000` | See [Selfie Timelapse](../services/selfie-timelapse.md) |
| `ci.itayvak.com`         | `woodpecker-server:8000` | See [Woodpecker CI](../services/woodpecker.md) |
| `browser.itayvak.com`    | `chromium:3000`     | See [Remote browser](../services/remote-browser.md) |
| `money.itayvak.com`      | `wtfimma:3000`      | See [WTFIMMA](../services/wtfimma.md) |
| `registry.itayvak.com`   | `zot:5000`          | See [Container registry](../services/registry.md) |

The Caddyfile also has a commented-out `testing.itayvak.com` block. Uncomment it and point it at a container to try a new app on a temporary address.

## HTTPS

Caddy handles HTTPS by itself. For every subdomain in the Caddyfile it requests a certificate from a public certificate authority, keeps it in `/apps/data/caddy`, and renews it before it expires. There is nothing to configure per service.

This only works if Caddy is reachable from the internet on ports 80 and 443, see [Router](router.md).

## Cloudflare only

Every site except `registry.itayvak.com` drops requests that don't come from [Cloudflare's IP ranges](https://www.cloudflare.com/ips/), so nobody can reach them by connecting to the home IP directly. This matters because `minecraft.itayvak.com` is not proxied, so the home IP is public, see [Minecraft](../services/minecraft.md#public-access).

- The ranges are in the `(cloudflare_only)` snippet in the Caddyfile. If Cloudflare changes them, the sites stop loading, and the list needs updating.
- Each site imports it as the first thing inside `route { }`. Caddy's default order runs `reverse_proxy` before `abort`, so without `route` the check would do nothing.
- The registry is left out on purpose, so that big pushes can skip Cloudflare, see [Container registry](../services/registry.md#big-pushes-and-cloudflare).

To check that it works, a direct request should fail with no response, while the normal address still loads:

```bash
curl -k --resolve photos.itayvak.com:443:127.0.0.1 https://photos.itayvak.com/
```

## Sites behind TinyAuth

Sites with no login of their own are protected by [TinyAuth](../services/tinyauth.md): today `timelapse.itayvak.com` and `browser.itayvak.com`. Their Caddy blocks are built the same way. The `auth.itayvak.com` login page has the same Cloudflare check and headers, without the login check:

- **Cloudflare only,** like every other site, see [above](#cloudflare-only).
- **Login check.** `forward_auth tinyauth:3000` asks TinyAuth about every request, and sends visitors who aren't logged in to `auth.itayvak.com`. The real client IP is passed on from Cloudflare's `Cf-Connecting-Ip` header.
- **Everything is inside `route { }`,** so the Cloudflare check runs before anything else. Caddy's default order would run some handlers before `abort`.
- **Security headers** (from the `(security_headers)` snippet): HSTS, `X-Frame-Options DENY`, `nosniff`, `no-referrer`. Only these three sites use it, because on other apps these headers can break features such as frames or CSRF checks.

To protect a new site, copy the `timelapse.itayvak.com` block and allow the domain in TinyAuth, see [TinyAuth](../services/tinyauth.md#protecting-a-new-site).

## Adding a new service

1. Put the service's container on the `homelab` network in its compose file:

    ```yaml
    services:
      myapp:
        container_name: myapp
        networks:
          - homelab

    networks:
      homelab:
        external: true
    ```

2. Add a block to `/apps/deploy/caddy/config/Caddyfile`:

    ```text
    myapp.itayvak.com {
        route {
            import cloudflare_only
            reverse_proxy myapp:8080
        }
    }
    ```

3. Check the file and reload Caddy without restarting it:

    ```bash
    docker exec caddy caddy validate --config /etc/caddy/Caddyfile
    docker exec caddy caddy reload --config /etc/caddy/Caddyfile
    ```

4. Open the new address. The first request can take a few seconds while Caddy gets the certificate.
5. Add the service to the [Services](../services/index.md) table.

No DNS change is needed, because the wildcard record already covers every subdomain, see [Domain](domain.md#wildcard-record-and-ddns).

## Troubleshooting

- **502 Bad Gateway:** Caddy can't reach the container. Check that the container is running, that it is on the `homelab` network (`docker network inspect homelab`), and that the port in the Caddyfile is the port the app listens on inside the container.
- **Certificate errors on a new subdomain:** look at the Caddy logs with `docker logs caddy`. Caddy needs ports 80 and 443 reachable from the internet to get a certificate.
- **A site doesn't load at all (connection closed, no error page):** the request probably didn't come from a Cloudflare IP, see [Cloudflare only](#cloudflare-only). Check that the DNS record is still proxied, and that Cloudflare's IP ranges haven't changed.
- **A change is not picked up:** validate and reload Caddy as shown above, or restart it with `docker compose restart` in `/apps/deploy/caddy`.
