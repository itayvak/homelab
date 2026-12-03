# Services

These are the services I currently have on the homelab:

| Service Name | What It Is                                    | Subdomain                                                | Has Backups |
| ------------ | --------------------------------------------- | -------------------------------------------------------- | ----------- |
| Immich       | Photo service, Google Photos replacement      | [photos.itayvak.com](https://photos.itayvak.com)         | Yes         |
| Vaultwarden  | Private server for Bitwarden password manager | [passwords.itayvak.com](https://passwords.itayvak.com)   | Yes         |
| SiYuan       | Note taking app, Notion replacement           | [notes.itayvak.com](https://notes.itayvak.com)           | Yes         |
| Planka       | Kanban project manager                        | [boards.itayvak.com](https://boards.itayvak.com)         | No          |
| Secret       | Secret                                        | [secret.itayvak.com](https://secret.itayvak.com)         | No          |
| DDNS         | Auto DNS updater for Cloudflare               | None                                                     | No          |
| Caddy        | Reverse proxy                                 | None                                                     | No          |
| Beszel       | Server and container monitoring               | [monitoring.itayvak.com](https://monitoring.itayvak.com) | No          |
| MkDocs       | Frontend for the documentation                | [docs.itayvak.com](https://docs.itayvak.com)             | No          |
| Album Player | Spotify album picker (single static page) | [albums.itayvak.com](https://albums.itayvak.com)         | No          |
| Selfie Timelapse | Makes timelapse videos of a person from Immich photos (login at auth.itayvak.com) | [timelapse.itayvak.com](https://timelapse.itayvak.com) | No |
| Chromium | Remote browser for browsing through the homelab from the work PC (login at auth.itayvak.com) | [browser.itayvak.com](https://browser.itayvak.com) | No |
| Woodpecker CI | CI that runs pipelines for my GitHub repos (login with GitHub) | [ci.itayvak.com](https://ci.itayvak.com) | No |
| Minecraft    | Vanilla Minecraft 1.6.4 server, whitelist only. Tailscale only, not public, see [Remote access](networking/remote-access.md#minecraft) | `mc.itayvak.com:25565` | No |

Backups are described in [Backups](backups/index.md).
