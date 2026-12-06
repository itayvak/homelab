# Woodpecker CI

`ci.itayvak.com` is [Woodpecker CI](https://woodpecker-ci.org/) (`/apps/deploy/woodpecker`). It runs pipelines for my GitHub repos. A repo gets a pipeline by adding a `.woodpecker.yml` (or a `.woodpecker/` folder) and enabling the repo in the web UI.

- **Two containers.** `woodpecker-server` is the web UI and API. `woodpecker-agent` connects to it on `woodpecker-server:9000` and runs the pipeline steps, up to 2 pipelines at a time (`WOODPECKER_MAX_WORKFLOWS`).
- **Login is with GitHub,** through an OAuth app on my GitHub account. Its homepage is `https://ci.itayvak.com` and its callback URL is `https://ci.itayvak.com/authorize`. Only `itayvak` can log in (`WOODPECKER_ADMIN`, with `WOODPECKER_OPEN=false`).
- **No TinyAuth.** GitHub sends webhooks to `ci.itayvak.com/api/hook` when I push, and the GitHub login also redirects here, so there can't be a login page in front. It still has the [Cloudflare-only check](../networking/reverse-proxy.md#cloudflare-only) like the other sites, since webhooks and the login redirect both arrive through Cloudflare.
- **Secrets** are in `/apps/deploy/woodpecker/.env`: the OAuth app's client ID and secret, the agent secret that the server and agent share, and the gRPC secret that signs their connection. Without a fixed gRPC secret, the server makes a new one on every restart and the agent loses its connection.
- **Building and pushing Docker images** to my registry is explained in [Container registry](registry.md#pushing-from-woodpecker-ci).
- **Data** is in `/apps/data/woodpecker/server` (an SQLite database with repos, pipeline history and pipeline secrets). It isn't backed up. If it is lost, I log in again, re-enable the repos and re-enter the pipeline secrets.

## Who can run pipelines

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
    Pipeline containers can still reach the internet and the home network, for example Immich at `10.100.102.5:2283`. Only enable repos whose code I trust.

