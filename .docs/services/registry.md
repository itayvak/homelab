# Container registry

`registry.itayvak.com` is my private registry for Docker images of my own projects. It runs [Zot](https://zotregistry.dev/) (`/apps/deploy/zot`, the `zot` container). Opening the address in a browser shows Zot's web UI, where you can browse the images.

- **Login is needed for everything.** There is no anonymous access, so without a user and token nobody can see or pull an image.
- **Users are people or machines**, like `itayvak`, `laptop` or `ci`. Each one gets a long random token as its password. Users and their token hashes are in `/apps/data/zot/htpasswd`, see [Users and tokens](#users-and-tokens).
- **Images** are stored in `/apps/storage/media/zot` (HDD). They aren't backed up, since every image can be rebuilt from its project.
- **Old images are cleaned up** automatically. Each repository keeps its 10 most recently pushed tags, and untagged images are deleted. Nothing is deleted before it is 24 hours old. The rules are under `storage.retention` in `/apps/deploy/zot/config.json`.

## Permissions

The permissions are set under `http.accessControl` in `/apps/deploy/zot/config.json`:

| Who                                          | Can                                             |
| -------------------------------------------- | ----------------------------------------------- |
| `itayvak` (`adminPolicy`)                     | Everything: pull, push, overwrite tags, delete  |
| Users in the `push` group (`groups.push.users`) | Pull, push new images and overwrite tags      |
| Every other user (`defaultPolicy`)            | Pull only                                       |
| Not logged in (`anonymousPolicy`)             | Nothing                                         |

So a new user can only pull until I add them to the `push` group.

A repository can also have its own entry under `repositories`, next to `**`. Zot then uses only that entry for the repository and ignores `**`, so the entry has to list everything again, including the `push` group. This is how a CI user gets push access to one repository only:

| Repository | Who can push, besides `itayvak` | Everyone else logged in |
| ---------- | -------------------------------- | ------------------------ |
| `wtfimma`  | `ci` and the `push` group        | Pull only                |

## Users and tokens

`add-user.sh` creates a user with a random token, and prints the token once. Only a hash of it is stored, so a lost token can't be recovered, only replaced:

```bash
cd /apps/deploy/zot
./add-user.sh laptop
```

Running it again for an existing user gives that user a new token, and the old one stops working. Zot reads the htpasswd file again when it changes, so no restart is needed.

- **Remove a user:** delete their line from `/apps/data/zot/htpasswd`.
- **Let a user push:** add their name to `groups.push.users` in `config.json`, then recreate the container with `docker compose up -d --force-recreate`. Zot often misses this change on its own: `config.json` is mounted as a single file, and many tools save by replacing the file, which the running container doesn't see. Recreating always works.

The `itayvak` token was saved to `/apps/secrets/zot-itayvak-token` when the registry was set up. Move it into Vaultwarden and delete the file.

## Pushing and pulling

```bash
docker login registry.itayvak.com -u <USER>      # paste the token as the password
docker tag myapp registry.itayvak.com/myapp:1.0
docker push registry.itayvak.com/myapp:1.0
docker pull registry.itayvak.com/myapp:1.0
```

## Pulling on the homelab

Services on the homelab that run my own images, like [WTFIMMA](wtfimma.md), pull them as the `homelab` user. It isn't in the `push` group, so it can only pull. Docker on the host is logged in with it, as `itayvak`, and keeps the token in `~/.docker/config.json`. To set it up again, or to replace the token:

```bash
cd /apps/deploy/zot
./add-user.sh homelab
docker login registry.itayvak.com -u homelab   # paste the token
```

## Big pushes and Cloudflare

`registry.itayvak.com` goes through the Cloudflare proxy like every other site, see [Domain](../networking/domain.md). Cloudflare rejects uploads over 100 MB, and `docker push` uploads each image layer in one request. So **a push with a layer over 100 MB fails** through Cloudflare with `413 Request Entity Too Large`. Pulls aren't limited.

To push a big image, make the computer skip Cloudflare by pointing the name straight at the homelab in its hosts file (`/etc/hosts`, or `C:\Windows\System32\drivers\etc\hosts` on Windows):

```text
10.100.102.5    registry.itayvak.com    # at home
100.73.163.72   registry.itayvak.com    # anywhere else, on Tailscale
```

The name and certificate stay the same, so Docker doesn't notice anything else. Remove the line afterwards, because with it the registry only works at home or on Tailscale. This is also why the Caddy block for the registry isn't [Cloudflare only](../networking/reverse-proxy.md#sites-behind-tinyauth).

## Pushing from Woodpecker CI

A repo in [Woodpecker](woodpecker.md) can build its image and push it here on every push to `main`. This works within Woodpecker's locked-down settings (no privileged steps, repos not trusted):

- **Kaniko builds the image.** The usual Docker plugin (`docker-buildx`) needs privileged mode, which is turned off. [Kaniko](https://woodpecker-ci.org/plugins/kaniko) builds images without Docker and without privileges.
- **The push skips Cloudflare.** The step adds the homelab's Tailscale IP for `registry.itayvak.com` to its own `/etc/hosts`, so big layers don't hit the [100 MB limit](#big-pushes-and-cloudflare). Woodpecker's `extra_hosts` option would be the usual way, but it only works in trusted repos.
- **It's a `commands` step, not a plugin step,** because a plugin step can't run commands. It uses the plugin's image and runs the plugin's script (`/kaniko/plugin.sh`) by hand. The plugin's settings are passed as `PLUGIN_*` environment variables, for example `PLUGIN_DOCKERFILE` and `PLUGIN_CONTEXT` for the `dockerfile` and `context` settings on the [plugin page](https://woodpecker-ci.org/plugins/kaniko).

### One-time setup

1. Create a `ci` user, if it doesn't exist yet (`./add-user.sh ci` in `/apps/deploy/zot`). Don't add it to the `push` group, since that would let it push to every repository.

2. Let `ci` push to this repository only. Add an entry for it under `http.accessControl.repositories` in `config.json`, next to `**`, then recreate the container with `docker compose up -d --force-recreate`:

    ```json
    "myapp": {
      "anonymousPolicy": [],
      "defaultPolicy": ["read"],
      "policies": [
        { "groups": ["push"], "actions": ["read", "create", "update"] },
        { "users": ["ci"], "actions": ["read", "create", "update"] }
      ]
    }
    ```

    `update` is needed because every build overwrites the `latest` tag. `delete` isn't given: the [cleanup](#container-registry) deletes old tags.

3. In Woodpecker, open the repo's **Settings → Secrets** and add a secret named `registry_token` with the `ci` token. Don't limit it to plugins only, since this step isn't a plugin step.

One `ci` user can serve every repo, with one entry per repository. If a repo should be cut off on its own later, give it its own user instead (`./add-user.sh ci-myapp`).

### The pipeline

With a `Dockerfile` in the root of the repo, add this `.woodpecker.yml`, and change `myapp` to the image name:

```yaml
when:
  - event: push
    branch: main

steps:
  - name: publish-image
    image: woodpeckerci/plugin-kaniko:2.3.5
    # The Kaniko image has no /bin/sh, so run the commands with its own shell.
    # $$ keeps Woodpecker from replacing $CI_SCRIPT before the step starts.
    entrypoint: ["/busybox/sh", "-c", "echo $$CI_SCRIPT | base64 -d | /busybox/sh -e"]
    environment:
      PLUGIN_REGISTRY: registry.itayvak.com
      PLUGIN_REPO: myapp
      PLUGIN_TAGS: latest,${CI_COMMIT_SHA:0:8}
      PLUGIN_USERNAME: ci
      PLUGIN_PASSWORD:
        from_secret: registry_token
    commands:
      # Skip Cloudflare (100 MB upload limit): reach the homelab over Tailscale
      - echo "100.73.163.72 registry.itayvak.com" >> /etc/hosts
      - /kaniko/plugin.sh
```

Every push to `main` then publishes `registry.itayvak.com/myapp:latest`, and a tag with the first 8 characters of the commit, like `myapp:3f9c2a1b`. Since the [cleanup](#container-registry) keeps the 10 most recently pushed tags, the last 9 or so commits stay available next to `latest`.

This pipeline was tested on 2026-12-04 with `woodpecker-cli exec`, running untrusted like my repos, building an image with a 120 MB layer.
