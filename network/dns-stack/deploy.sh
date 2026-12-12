#!/bin/bash

set -e
cd "$(dirname "${BASH_SOURCE[0]}")"

# Local secrets live outside git (see repo .gitignore)
if [ ! -f .env ]; then
    echo "Missing network/dns-stack/.env. Copy .env.example to .env and set PIHOLE_PASSWORD." >&2
    exit 1
fi
if [ ! -f authelia/users_database.yml ]; then
    echo "Missing authelia/users_database.yml. Copy users_database.yml.example and set your password hash:" >&2
    echo "  docker run --rm authelia/authelia:latest authelia crypto hash generate argon2" >&2
    exit 1
fi
mkdir -p authelia/secrets
for name in jwt_secret session_secret storage_encryption_key; do
    if [ ! -s "authelia/secrets/$name" ]; then
        # A new storage key can't read an existing Authelia database
        if [ "$name" = storage_encryption_key ] && [ -f authelia/db.sqlite3 ]; then
            echo "authelia/db.sqlite3 exists but authelia/secrets/storage_encryption_key is missing." >&2
            echo "Put the key the database was created with into that file (see network/README.md)." >&2
            exit 1
        fi
        echo "Generating authelia/secrets/$name"
        ( umask 077; openssl rand -hex 32 > "authelia/secrets/$name" )
    fi
done
chmod 700 authelia/secrets

# Deploy the stack
echo "Bringing up the Network Stack..."
docker compose up -d

# Uptime Kuma keeps its own login. On a fresh install, open it right away and
# create the admin account, because port 3001 is reachable on the LAN.

echo "Deployment complete. If Uptime Kuma is new, open http://<this-node>:3001 now and create its admin account."
