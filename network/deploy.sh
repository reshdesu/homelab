#!/bin/bash
# network/deploy.sh - Master Deployment Script for Loki Node
# This script automates the update of the Loki network stack.

set -e

# Define paths relative to this script (which is in network/)
STACK_DIR="dns-stack"
ENV_FILE="$STACK_DIR/.env"
ENV_EXAMPLE="$STACK_DIR/.env.example"

# Load environment variables from .env file if it exists
if [ -f "$ENV_FILE" ]; then
    export $(grep -v '^#' "$ENV_FILE" | xargs)
fi

# If .env doesn't exist, create it from .env.example
if [ ! -f "$ENV_FILE" ]; then
    echo "Creating $ENV_FILE from $ENV_EXAMPLE..."
    cp "$ENV_EXAMPLE" "$ENV_FILE"
    echo "Please update the $ENV_FILE file with your secrets and restart the script."
    exit 1
fi

# Default values if not provided in .env
# We use a relative path from the project root (two levels up from network/dns-stack/)
# But since we run from network/, it's one level up.
CONFIG_ROOT=${CONFIG_ROOT:-"$(pwd)/../config"}
DOMAIN_NAME=${DOMAIN_NAME:-"loki.lab"}

echo "=== Starting Deployment for Loki ==="
echo "CONFIG_ROOT: $CONFIG_ROOT"

# 1. Update Repository
echo "Updating local repository..."
if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    git pull origin main
else
    echo "Not in a git repository, skipping git pull."
fi

# 2. Verify CONFIG_ROOT
if [ ! -d "$CONFIG_ROOT" ]; then
    echo "Warning: CONFIG_ROOT ($CONFIG_ROOT) does not exist. Creating it..."
    mkdir -p "$CONFIG_ROOT"
fi

# 3. Apply Configuration Changes
echo "Applying Docker configurations..."
# If there are specific config files to sync, do it here:
# cp -r ./config/* "$CONFIG_ROOT/"

# 4. Restart Services
echo "Restarting Docker containers..."
docker-compose -f "$STACK_DIR/docker-compose.yml" up -d --force-recreate

# 5. Status Summary
echo "=== Deployment Complete ==="
docker ps --format "table {{.Name}}\t{{.Status}}\t{{.Ports}}"