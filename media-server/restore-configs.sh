#!/bin/bash
# restore-configs.sh - Restore the live config directory (CONFIG_ROOT) from a backup tarball in /mnt/media/Backups/
# Run this script from the media-server/ folder of the homelab repository.

set -e

BACKUP_DIR="/mnt/media/Backups"

echo "=========================================================="
echo "Starting Arr Stack Config Restoration..."
echo "=========================================================="

if [ ! -d "./arr-stack" ]; then
    echo "Error: Please run this script from the media-server/ folder of the homelab repository."
    exit 1
fi

CONFIG_ROOT="${CONFIG_ROOT:-$(grep -E '^CONFIG_ROOT=' ./arr-stack/.env 2>/dev/null | tail -n 1 | cut -d= -f2- | tr -d '"')}"
CONFIG_ROOT="${CONFIG_ROOT:-/home/reshdesu/data/config}"
CONFIG_PARENT="$(dirname "$CONFIG_ROOT")"
CONFIG_NAME="$(basename "$CONFIG_ROOT")"

# Find the latest backup
LATEST_BACKUP=$(ls -t "$BACKUP_DIR"/arr-stack-config-*.tar.gz 2>/dev/null | head -n 1)

if [ -z "$LATEST_BACKUP" ]; then
    echo "Error: No backup file found in $BACKUP_DIR matching 'arr-stack-config-*.tar.gz'"
    exit 1
fi

echo "Found latest backup: $LATEST_BACKUP"
echo "It will be restored into: $CONFIG_ROOT"
# Archives store a single top-level folder (normally "config"); make sure it matches.
ARCHIVE_TOP="$(tar -tzf "$LATEST_BACKUP" | head -n 1 | cut -d/ -f1)"
if [ "$ARCHIVE_TOP" != "$CONFIG_NAME" ]; then
    echo "Error: archive top folder is '$ARCHIVE_TOP' but CONFIG_ROOT ends in '$CONFIG_NAME'. Aborting."
    exit 1
fi
read -p "Are you sure you want to restore this backup? This will overwrite your current configs! (y/N) " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "Restoration cancelled."
    exit 0
fi

# 1. Stop stack
echo "Stopping Docker containers..."
sudo docker compose -f ./arr-stack/docker-compose.yml down || true

# 2. Extract backup
echo "Extracting backup to $CONFIG_PARENT/..."
# Keep the current config aside (not deleted) so a bad restore can be undone
if [ -d "$CONFIG_ROOT" ]; then
    sudo mv "$CONFIG_ROOT" "$CONFIG_ROOT.before-restore-$(date +%F-%H%M%S)"
fi
sudo tar -xzf "$LATEST_BACKUP" -C "$CONFIG_PARENT/"

# 3. Fix permissions
USER_UID=$(id -u)
USER_GID=$(id -g)
echo "Fixing permissions to match current user ($USER_UID:$USER_GID)..."
sudo chown -R "$USER_UID":"$USER_GID" "$CONFIG_ROOT"

# Remove pid files to prevent startup locks in docker
find "$CONFIG_ROOT"/ -name "*.pid" -type f -delete 2>/dev/null || true

# 4. Start containers
echo "Starting Docker containers..."
sudo docker compose -f ./arr-stack/docker-compose.yml up -d

echo "=========================================================="
echo "Restoration complete! All services started."
echo "=========================================================="
