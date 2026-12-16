#!/bin/bash
# backup-configs.sh - Back up the live Docker config directory (CONFIG_ROOT) to /mnt/media/Backups/
# Run this script from the media-server/ folder of the homelab repository.

set -e

BACKUP_DIR="/mnt/media/Backups"
BACKUP_FILE="$BACKUP_DIR/arr-stack-config-$(date +%F).tar.gz"

echo "=========================================================="
echo "Starting Arr Stack Config Backup..."
echo "=========================================================="

if [ ! -d "./arr-stack" ]; then
    echo "Error: Please run this script from the media-server/ folder of the homelab repository."
    exit 1
fi

# Back up the folder the containers actually mount. docker-compose.yml reads
# CONFIG_ROOT from arr-stack/.env; this script runs as root from cron, so $HOME
# can't be used as a fallback.
CONFIG_ROOT="${CONFIG_ROOT:-$(grep -E '^CONFIG_ROOT=' ./arr-stack/.env 2>/dev/null | tail -n 1 | cut -d= -f2- | tr -d '"')}"
CONFIG_ROOT="${CONFIG_ROOT:-/home/reshdesu/data/config}"
if [ ! -d "$CONFIG_ROOT/sonarr" ] || [ ! -d "$CONFIG_ROOT/radarr" ]; then
    echo "Error: $CONFIG_ROOT doesn't look like the live config folder (no sonarr/ or radarr/). Aborting."
    exit 1
fi
CONFIG_PARENT="$(dirname "$CONFIG_ROOT")"
CONFIG_NAME="$(basename "$CONFIG_ROOT")"

# 1. Ensure backup directory exists
mkdir -p "$BACKUP_DIR"

# 2. Stop containers briefly to prevent writes during backup (critical for SQLite database integrity)
echo "Stopping Docker containers to ensure consistent database states..."
sudo docker compose -f ./arr-stack/docker-compose.yml stop

# 3. Create tarball (exclusing Plex Cache to save space and time)
echo "Archiving configs to $BACKUP_FILE (this may take a moment)..."
echo "Source: $CONFIG_ROOT"
sudo tar --exclude="$CONFIG_NAME/plex/Library/Application Support/Plex Media Server/Cache" \
         -czf "$BACKUP_FILE" -C "$CONFIG_PARENT" "$CONFIG_NAME"

# 4. Start containers back up
echo "Restarting Docker containers..."
sudo docker compose -f ./arr-stack/docker-compose.yml start

# 5. Rotate backups: Keep only the most recent 7 backups
RETENTION_DAYS=7
echo "Cleaning up backups older than $RETENTION_DAYS days..."
find "$BACKUP_DIR" -name "arr-stack-config-*.tar.gz" -type f -mtime +$RETENTION_DAYS -delete

echo "=========================================================="
echo "Backup complete! File saved to:"
echo "  $BACKUP_FILE"
echo "Backup rotation complete (kept last $RETENTION_DAYS backups)."
echo "=========================================================="
