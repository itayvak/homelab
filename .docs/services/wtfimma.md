# WTFIMMA

`money.itayvak.com` is WTFIMMA, my own app for tracking where my money goes (`/apps/deploy/wtfimma`). Its source is in `~/personal_projects/wtfimma`. It has its own login, so it isn't behind TinyAuth, only [Cloudflare only](../networking/reverse-proxy.md#cloudflare-only) like the other sites.

| Container          | What it is                                                                 |
| ------------------ | -------------------------------------------------------------------------- |
| `wtfimma`          | The app, from `registry.itayvak.com/wtfimma:latest`, on port `3000`         |
| `wtfimma_postgres` | PostgreSQL 17, data in `/apps/data/wtfimma/db-data`                         |

- **The database is only on a private `db` network** inside the compose project, not on `homelab`, so no other container can reach it. Its password is in `/apps/deploy/wtfimma/.env` (`POSTGRES_PASSWORD`).
- **The app creates its tables on start**, and only adds what's missing, so it's safe to start it on an existing database.
- **No backups.** The data can be rebuilt by importing the bank statements again.

## The image

Every push to `main` in the app's repo builds the image in [Woodpecker](woodpecker.md) and pushes it to the [registry](registry.md) as `wtfimma:latest` and `wtfimma:<commit>`. The homelab pulls it as the `homelab` user, see [Pulling on the homelab](registry.md#pulling-on-the-homelab).

To deploy a new version:

```bash
cd /apps/deploy/wtfimma
docker compose pull
docker compose up -d
```

To go back to an older version, change `latest` in `docker-compose.yml` to the 8-character commit tag, like `wtfimma:894d3131`. The registry keeps the 10 most recent tags.

## Where the data came from

On 2026-12-06 the data was copied from the dev database (`wtfimma-dev-db`, run from the app's repo), without the login sessions:

```bash
docker exec wtfimma-dev-db pg_dump -U wtfimma -d wtfimma --no-owner --exclude-table-data=sessions \
  | docker exec -i wtfimma_postgres psql -q -U wtfimma -d wtfimma -v ON_ERROR_STOP=1
```

The same command copies it again, but only into an empty database. To start over, stop the stack and delete `/apps/data/wtfimma/db-data` first (it's owned by the container's user, so it needs `sudo`).
