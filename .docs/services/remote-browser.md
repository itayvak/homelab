# Remote browser

`browser.itayvak.com` is [linuxserver/chromium](https://docs.linuxserver.io/images/docker-chromium/) (`/apps/deploy/chromium`, the `chromium` container): a Chromium running on the homelab that I use from a browser tab on my work PC, so sites are reached from the home connection instead of the work network. The picture is streamed over a websocket, so everything goes through Cloudflare and Caddy like a normal page, and no extra port is needed.

- **[TinyAuth](tinyauth.md) login** at `auth.itayvak.com`. The domain is allowed with the `TINYAUTH_APPS_BROWSER_*` settings in `tinyauth/docker-compose.yaml`.
- **The container's own login is filled in automatically.** The container has its own username and password (`CUSTOM_USER` and `PASSWORD` in `/apps/deploy/chromium/.env`). After the TinyAuth login, TinyAuth returns them as a basic auth header, and Caddy copies it into every request (`copy_headers Authorization`), so I never type them. The same values are in `/apps/deploy/tinyauth/.env` as `BROWSER_USER` and `BROWSER_PASSWORD`. To change them, change both files and recreate both containers.
- **Cloudflare only**, with the `(cloudflare_only)` snippet and `route { }` block, see [Sites behind TinyAuth](../networking/reverse-proxy.md#sites-behind-tinyauth).
- **Files.** The sidebar's file panel serves `~/Downloads` (`FILE_MANAGER_PATH`), so downloads can be fetched to the work PC and uploads land there.
- **Data.** The browser profile (logins, history, bookmarks) and downloads are in `/apps/data/chromium`. They aren't backed up.

