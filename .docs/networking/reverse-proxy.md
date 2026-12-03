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
| `photos.itayvak.com`     | `immich_server:2283` | See [Immich](#immich)                |
| `passwords.itayvak.com`  | `vaultwarden:80`    |                                      |
| `notes.itayvak.com`      | `siyuan:6806`       |                                      |
| `boards.itayvak.com`     | `planka:1337`       |                                      |
| `docs.itayvak.com`       | `mkdocs:80`         |                                      |
| `monitoring.itayvak.com` | `beszel:8090`       |                                      |
| `secret.itayvak.com`     | `youaregay:80`      | A joke website                       |
| `albums.itayvak.com`     | `album-player:80`   | Static Spotify album picker page     |
| `auth.itayvak.com`       | `tinyauth:3000`     | See [TinyAuth login](#tinyauth-login) |
| `timelapse.itayvak.com`  | `selfie-timelapse:5000` | See [Selfie Timelapse](#selfie-timelapse) |
| `ci.itayvak.com`         | `woodpecker-server:8000` | See [Woodpecker CI](#woodpecker-ci) |
| `browser.itayvak.com`    | `chromium:3000`     | See [Remote browser](#remote-browser) |

The Caddyfile also has a commented-out `testing.itayvak.com` block. Uncomment it and point it at a container to try a new app on a temporary address.

## HTTPS

Caddy handles HTTPS by itself. For every subdomain in the Caddyfile it requests a certificate from a public certificate authority, keeps it in `/apps/data/caddy`, and renews it before it expires. There is nothing to configure per service.

This only works if Caddy is reachable from the internet on ports 80 and 443, see [Router](router.md).

## Immich

Immich is reachable in two ways:

| Address                                              | Path                                             | Use                              |
| ---------------------------------------------------- | ------------------------------------------------ | -------------------------------- |
| `https://photos.itayvak.com`                         | Cloudflare, then Caddy                           | From anywhere                    |
| `http://192.168.1.221:2283`                          | Directly to the `immich_server` container        | On the home network, large uploads |

Traffic through Cloudflare has an upload size limit that I can't change, so large photo and video uploads through the domain can fail. On the home network I use the direct address instead. Immich publishes port 2283 on the homelab for this, and it bypasses both Cloudflare and Caddy. That means no HTTPS on this address, so it is only for the local network and must not be forwarded on the router, see [Router](router.md).

The Caddyfile route for Immich is a plain reverse proxy, with no special upload settings. Settings such as a larger request size or longer timeouts would not help, because the limit is on Cloudflare's side, and traffic through the domain always passes through Cloudflare first.

## TinyAuth login

Apps that have no login of their own sit behind [TinyAuth](https://github.com/tinyauthapp/tinyauth), a login page at `auth.itayvak.com` (`/apps/deploy/tinyauth`, the `tinyauth` container). Today that's [Selfie Timelapse](#selfie-timelapse) and the [remote browser](#remote-browser). Caddy asks TinyAuth about every request to a protected site (`forward_auth`), and sends visitors who aren't logged in to the login page.

- **Login.** The username and password hash are in `/apps/deploy/tinyauth/.env`. A session lasts 12 hours. 3 wrong passwords lock the username for 5 minutes.
- **Only listed domains are allowed.** TinyAuth denies every domain except the ones in its `TINYAUTH_APPS_*` settings. To protect a new site, add a `TINYAUTH_APPS_<NAME>_CONFIG_DOMAIN` and `_USERS_ALLOW` pair to its compose file, and copy the `timelapse.itayvak.com` block in the Caddyfile.
- **Cloudflare only.** Requests that don't come from [Cloudflare's IP ranges](https://www.cloudflare.com/ips/) are dropped, on `auth.` and on every protected site, so nobody can reach them by connecting to the home IP directly. The ranges are in the `(cloudflare_only)` snippet in the Caddyfile. If Cloudflare changes them, the sites stop loading, and the list needs updating.
- **Everything is inside `route { }`,** so the Cloudflare check runs before anything else. Caddy's default order would run some handlers before `abort`.
- **Security headers:** HSTS, `X-Frame-Options DENY`, `nosniff`, `no-referrer`.

TinyAuth's session cookie is set on `.itayvak.com`, so the browser also sends it to the other subdomains. It only grants access to the domains listed in its settings.

TinyAuth only redirects browsers to the login page. Other clients, like `curl` without a browser user agent, get a plain 401.

To change the password, create a new hash and put it in `TINYAUTH_USERS` in `.env` (in single quotes), then recreate the container:

```bash
docker run --rm ghcr.io/tinyauthapp/tinyauth:latest user create --username itayvak --password '<NEW_PASSWORD>'
cd /apps/deploy/tinyauth && docker compose up -d
```

## Selfie Timelapse

`timelapse.itayvak.com` is [Immich Selfie Timelapse](https://github.com/ArnaudCrl/immich-automated-selfie-timelapse) (`/apps/deploy/selfie-timelapse`). It makes timelapse videos of a person from their Immich photos. The app has no login of its own and shows faces from the whole photo library, so it's behind the [TinyAuth login](#tinyauth-login):

- **TinyAuth login** at `auth.itayvak.com`. The domain is allowed with the `TINYAUTH_APPS_TIMELAPSE_*` settings in `tinyauth/docker-compose.yaml`.
- **Cloudflare only**, with the `(cloudflare_only)` snippet and `route { }` block.

The container publishes no port. It talks to Immich directly at `immich_server:2283` on the `homelab` network, with an Immich API key in `/apps/deploy/selfie-timelapse/.env`. Its settings are in `/apps/data/selfie-timelapse`, and the generated photos and videos are in `/apps/storage/media/selfie-timelapse`. Neither is backed up, since everything can be generated again.

It's a one-off tool, so I can stop it with `docker compose down` when I'm not using it. The route then shows a 502 after login. If I remove it for good, TinyAuth has nothing left to protect, so I can remove `tinyauth/`, `/apps/data/tinyauth`, and the `auth.itayvak.com` block and `(cloudflare_only)` snippet in the Caddyfile too.

## Remote browser

`browser.itayvak.com` is [linuxserver/chromium](https://docs.linuxserver.io/images/docker-chromium/) (`/apps/deploy/chromium`, the `chromium` container): a Chromium running on the homelab that I use from a browser tab on my work PC, so sites are reached from the home connection instead of the work network. The picture is streamed over a websocket, so everything goes through Cloudflare and Caddy like a normal page, and no extra port is needed.

- **TinyAuth login** at `auth.itayvak.com`. The domain is allowed with the `TINYAUTH_APPS_BROWSER_*` settings in `tinyauth/docker-compose.yaml`.
- **The container's own login is filled in automatically.** The container has its own username and password (`CUSTOM_USER` and `PASSWORD` in `/apps/deploy/chromium/.env`). After the TinyAuth login, TinyAuth returns them as a basic auth header, and Caddy copies it into every request (`copy_headers Authorization`), so I never type them. The same values are in `/apps/deploy/tinyauth/.env` as `BROWSER_USER` and `BROWSER_PASSWORD`. To change them, change both files and recreate both containers.
- **Cloudflare only**, with the `(cloudflare_only)` snippet and `route { }` block, like Selfie Timelapse.
- **Files.** The sidebar's file panel serves `~/Downloads` (`FILE_MANAGER_PATH`), so downloads can be fetched to the work PC and uploads land there.
- **Data.** The browser profile (logins, history, bookmarks) and downloads are in `/apps/data/chromium`. They aren't backed up.

## Woodpecker CI

`ci.itayvak.com` is [Woodpecker CI](https://woodpecker-ci.org/) (`/apps/deploy/woodpecker`). It runs pipelines for my GitHub repos. A repo gets a pipeline by adding a `.woodpecker.yml` (or a `.woodpecker/` folder) and enabling the repo in the web UI.

- **Two containers.** `woodpecker-server` is the web UI and API. `woodpecker-agent` connects to it on `woodpecker-server:9000` and runs the pipeline steps, up to 2 pipelines at a time (`WOODPECKER_MAX_WORKFLOWS`).
- **Login is with GitHub,** through an OAuth app on my GitHub account. Its homepage is `https://ci.itayvak.com` and its callback URL is `https://ci.itayvak.com/authorize`. Only `itayvak` can log in (`WOODPECKER_ADMIN`, with `WOODPECKER_OPEN=false`).
- **No TinyAuth or Cloudflare-only block.** GitHub sends webhooks to `ci.itayvak.com/api/hook` when I push, and the GitHub login also redirects here, so the route has to be a plain reverse proxy.
- **Secrets** are in `/apps/deploy/woodpecker/.env`: the OAuth app's client ID and secret, the agent secret that the server and agent share, and the gRPC secret that signs their connection. Without a fixed gRPC secret, the server makes a new one on every restart and the agent loses its connection.
- **Data** is in `/apps/data/woodpecker/server` (an SQLite database with repos, pipeline history and pipeline secrets). It isn't backed up. If it is lost, I log in again, re-enable the repos and re-enter the pipeline secrets.

### Who can run pipelines

The agent has the Docker socket mounted, so it can start any container on the host. Pipeline steps run as normal, unprivileged containers, and only become root on the host if they run privileged or mount host folders (like the Docker socket). These settings keep that limited to me:

| Setting | Where | Effect |
| ------- | ----- | ------ |
| `WOODPECKER_OPEN=false`, `WOODPECKER_ADMIN=itayvak` | compose file | Only I can log in, so only I can enable repos and change their settings. |
| `WOODPECKER_REPO_OWNERS=itayvak` | compose file | Only repos owned by my GitHub account can be enabled. |
| `WOODPECKER_DEFAULT_APPROVAL_MODE=pull_requests` | compose file | Every pull request (from forks, Dependabot, or anyone else) waits for me to click **Approve** before it runs. My own pushes run directly. It's the default for new repos, and each repo can change it under **Settings → General → Approval**. Keep it at "pull requests" or stricter. |
| `WOODPECKER_PLUGINS_PRIVILEGED=` (empty) | compose file | No plugin is allowed to run privileged. |
| **Trusted** options off | repo **Settings → Project** | Privileged steps, host volumes and custom networks only work in repos marked as trusted. I don't turn these on. |

On the GitHub side, anyone with write access to an enabled repo can push and run a pipeline without approval, so I don't add collaborators to those repos.

!!! warning
    Pipeline containers can still reach the internet and the home network, for example Immich at `192.168.1.221:2283`. Only enable repos whose code I trust.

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
        reverse_proxy myapp:8080
    }
    ```

3. Check the file and reload Caddy without restarting it:

    ```bash
    docker exec caddy caddy validate --config /etc/caddy/Caddyfile
    docker exec caddy caddy reload --config /etc/caddy/Caddyfile
    ```

4. Open the new address. The first request can take a few seconds while Caddy gets the certificate.
5. Add the service to the [Services](../services.md) table.

No DNS change is needed, because the wildcard record already covers every subdomain, see [Domain](domain.md#wildcard-record-and-ddns).

## Troubleshooting

- **502 Bad Gateway:** Caddy can't reach the container. Check that the container is running, that it is on the `homelab` network (`docker network inspect homelab`), and that the port in the Caddyfile is the port the app listens on inside the container.
- **Certificate errors on a new subdomain:** look at the Caddy logs with `docker logs caddy`. Caddy needs ports 80 and 443 reachable from the internet to get a certificate.
- **A change is not picked up:** validate and reload Caddy as shown above, or restart it with `docker compose restart` in `/apps/deploy/caddy`.
