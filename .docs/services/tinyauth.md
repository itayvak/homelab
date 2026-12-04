# TinyAuth

Apps that have no login of their own sit behind [TinyAuth](https://github.com/tinyauthapp/tinyauth), a login page at `auth.itayvak.com` (`/apps/deploy/tinyauth`, the `tinyauth` container). Today that's [Selfie Timelapse](selfie-timelapse.md) and the [remote browser](remote-browser.md). Caddy asks TinyAuth about every request to a protected site (`forward_auth`), and sends visitors who aren't logged in to the login page. How those Caddy blocks are built (Cloudflare only, security headers) is in [Reverse proxy](../networking/reverse-proxy.md#sites-behind-tinyauth).

- **Login.** The username and password hash are in `/apps/deploy/tinyauth/.env`. A session lasts 12 hours. 3 wrong passwords lock the username for 5 minutes.
- **Only listed domains are allowed.** TinyAuth denies every domain except the ones in its `TINYAUTH_APPS_*` settings, see [Protecting a new site](#protecting-a-new-site).

TinyAuth's session cookie is set on `.itayvak.com`, so the browser also sends it to the other subdomains. It only grants access to the domains listed in its settings.

TinyAuth only redirects browsers to the login page. Other clients, like `curl` without a browser user agent, get a plain 401.

## Changing the password

To change the password, create a new hash and put it in `TINYAUTH_USERS` in `.env` (in single quotes), then recreate the container:

```bash
docker run --rm ghcr.io/tinyauthapp/tinyauth:latest user create --username itayvak --password '<NEW_PASSWORD>'
cd /apps/deploy/tinyauth && docker compose up -d
```


## Protecting a new site

1. Add a `TINYAUTH_APPS_<NAME>_CONFIG_DOMAIN` and `_USERS_ALLOW` pair to `/apps/deploy/tinyauth/docker-compose.yaml`, and recreate the container with `docker compose up -d`.
2. Copy the `timelapse.itayvak.com` block in the Caddyfile for the new subdomain, and reload Caddy, see [Reverse proxy](../networking/reverse-proxy.md#sites-behind-tinyauth).
