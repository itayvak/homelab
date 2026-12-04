# Selfie Timelapse

`timelapse.itayvak.com` is [Immich Selfie Timelapse](https://github.com/ArnaudCrl/immich-automated-selfie-timelapse) (`/apps/deploy/selfie-timelapse`). It makes timelapse videos of a person from their Immich photos. The app has no login of its own and shows faces from the whole photo library, so it's behind the [TinyAuth](tinyauth.md) login:

- **TinyAuth login** at `auth.itayvak.com`. The domain is allowed with the `TINYAUTH_APPS_TIMELAPSE_*` settings in `tinyauth/docker-compose.yaml`.
- **Cloudflare only**, with the `(cloudflare_only)` snippet and `route { }` block, see [Sites behind TinyAuth](../networking/reverse-proxy.md#sites-behind-tinyauth).

The container publishes no port. It talks to Immich directly at `immich_server:2283` on the `homelab` network, with an Immich API key in `/apps/deploy/selfie-timelapse/.env`. Its settings are in `/apps/data/selfie-timelapse`, and the generated photos and videos are in `/apps/storage/media/selfie-timelapse`. Neither is backed up, since everything can be generated again.

It's a one-off tool, so I can stop it with `docker compose down` when I'm not using it. The route then shows a 502 after login. To remove it for good, also delete its `timelapse.itayvak.com` block in the Caddyfile and the `TINYAUTH_APPS_TIMELAPSE_*` settings in TinyAuth. Keep TinyAuth itself, the [remote browser](remote-browser.md) still uses it.

