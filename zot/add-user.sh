#!/usr/bin/env bash
# Adds a registry user with a random token, or gives an existing user a new token.
# Prints the token once. Only its bcrypt hash is stored, in /apps/data/zot/htpasswd.
# Usage: ./add-user.sh <username>
set -euo pipefail

HTPASSWD=/apps/data/zot/htpasswd
user="${1:?usage: $0 <username>}"

if [[ ! "$user" =~ ^[a-z0-9][a-z0-9_-]*$ ]]; then
    echo "Username may only contain a-z, 0-9, _ and -" >&2
    exit 1
fi

token="$(openssl rand -hex 32)"
# htpasswd isn't installed on the host, so run it from the httpd image. -i reads the password
# from stdin, so the token doesn't show up in the process list.
line="$(docker run --rm -i httpd:2-alpine htpasswd -niB "$user" <<<"$token")"

touch "$HTPASSWD"
# Drop the user's old line, if there is one, then add the new one. Zot picks up the change by itself.
grep -v "^${user}:" "$HTPASSWD" > "$HTPASSWD.tmp" || true
echo "$line" >> "$HTPASSWD.tmp"
mv "$HTPASSWD.tmp" "$HTPASSWD"
chmod 600 "$HTPASSWD"

echo "User:  $user"
echo "Token: $token"
echo
echo "Save the token now, it can't be shown again. Log in with:"
echo "  docker login registry.itayvak.com -u $user"
