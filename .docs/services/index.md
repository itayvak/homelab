# Services

These are the services I currently have on the homelab. Services with more to explain have their own page, linked from the name and listed under Services in the menu.

| Service Name | What It Is                                    | Subdomain                                                | Has Backups |
| ------------ | --------------------------------------------- | -------------------------------------------------------- | ----------- |
| [Immich](immich.md) | Photo service, Google Photos replacement      | [photos.itayvak.com](https://photos.itayvak.com)         | Yes         |
| Vaultwarden  | Private server for Bitwarden password manager | [passwords.itayvak.com](https://passwords.itayvak.com)   | Yes         |
| SiYuan       | Note taking app, Notion replacement           | [notes.itayvak.com](https://notes.itayvak.com)           | Yes         |
| Planka       | Kanban project manager                        | [boards.itayvak.com](https://boards.itayvak.com)         | No          |
| Secret       | Secret                                        | [secret.itayvak.com](https://secret.itayvak.com)         | No          |
| [TinyAuth](tinyauth.md) | Login page for apps that have no login of their own | [auth.itayvak.com](https://auth.itayvak.com) | No |
| DDNS         | Auto DNS updater for Cloudflare               | None                                                     | No          |
| Caddy        | Reverse proxy                                 | None                                                     | No          |
| Beszel       | Server and container monitoring               | [monitoring.itayvak.com](https://monitoring.itayvak.com) | No          |
| MkDocs       | Frontend for the documentation                | [docs.itayvak.com](https://docs.itayvak.com)             | No          |
| Album Player | Spotify album picker (single static page) | [albums.itayvak.com](https://albums.itayvak.com)         | No          |
| [Selfie Timelapse](selfie-timelapse.md) | Makes timelapse videos of a person from Immich photos (login at auth.itayvak.com) | [timelapse.itayvak.com](https://timelapse.itayvak.com) | No |
| [Chromium](remote-browser.md) | Remote browser for browsing through the homelab from the work PC (login at auth.itayvak.com) | [browser.itayvak.com](https://browser.itayvak.com) | No |
| [Woodpecker CI](woodpecker.md) | CI that runs pipelines for my GitHub repos (login with GitHub) | [ci.itayvak.com](https://ci.itayvak.com) | No |
| [Container registry](registry.md) | Zot, a private Docker registry for my own projects' images (login with a user and token) | [registry.itayvak.com](https://registry.itayvak.com) | No |
| [WTFIMMA](wtfimma.md) | My own money tracker: imports bank statements and shows spending (own login) | [money.itayvak.com](https://money.itayvak.com) | No |
| [Minecraft](minecraft.md) | Vanilla Minecraft 1.6.4 server, whitelist only. Public, and also over Tailscale at `mc.itayvak.com`, see [Minecraft](minecraft.md) | `minecraft.itayvak.com` | No |

Backups are described in [Backups](../backups/index.md).
