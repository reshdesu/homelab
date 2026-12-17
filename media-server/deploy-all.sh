#!/bin/bash
# media-server/deploy-all.sh - The "One Command" to update the entire homelab.
# Run this from the odin node.

set -e

# Configuration
LOKI_USER="reshdesu"
LOKI_IP="192.168.50.243"

echo "=== Starting Global Homelab Update ==="

# 1. Update Media Server (local node)
echo "Updating Media Server..."
git pull origin main
cd media-server/
# Run the local setup or update logic
# ./setup.sh (This handles the local Caddy/Dashboard/etc)
# If we have a specific deploy script for media server, run it here.
cd ..

# 2. Update Network Node (Loki)
echo "Updating Network Node (Loki)..."
# SSH into Loki and run the deploy script
# We use -t to ensure interactive features work if needed
ssh -t ${LOKI_USER}@${LOKI_IP} "cd ~/homelab/network && ./deploy.sh"

echo "=== All nodes updated successfully! ==="
