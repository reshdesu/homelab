#!/bin/bash
# bootstrap.sh - Automated Fresh Install for Homelab Nodes
# This script prepares a new server for the homelab environment.

set -e

# --- Configuration ---
REPO_URL="https://github.com/reshdesu/homelab.git"

# --- Colors for output ---
GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}=== Homelab Bootstrap Script ===${NC}"

# 1. System Update & Upgrade
echo -e "${BLUE}Updating system packages...${NC}"
sudo apt-get update -y
sudo apt-get upgrade -y
sudo apt-get install -y curl wget git build-essential jq software-properties-common

# 2. Install Docker
if ! command -v docker >/dev/null 2>&1; then
    echo -e "${BLUE}Installing Docker...${NC}"
    curl -fsSL https://get.docker.com -o get-docker.sh
    sudo sh get-docker.sh
    sudo usermod -aG docker $USER
    rm get-docker.sh
fi

# 3. Install Docker Compose
if ! command -v docker-compose >/dev/null 2>&1; then
    echo -e "${BLUE}Installing Docker Compose...${NC}"
    curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /tmp/docker-compose
    sudo mv /tmp/docker-compose /usr/local/bin/docker-compose
    sudo chmod +x /usr/local/bin/docker-compose
fi

# 4. Install Tailscale
if ! command -v tailscale >/dev/null 2>&1; then
    echo -e "${BLUE}Installing Tailscale...${NC}"
    curl -fsSL https://tailscale.com/install.sh | sudo sh
fi

# 5. Repository Setup
# Check if we are already in a git repo
if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    if [ -d "homelab" ]; then
        echo -e "${GREEN}Repository folder 'homelab' already exists. Entering it...${NC}"
        cd homelab
    else
        echo -e "${BLUE}Cloning homelab repository...${NC}"
        # If the current directory is not empty (e.g., when running from the USB drive),
        # clone into a subdirectory named 'homelab'.
        if [ "$(ls -A .)" ]; then
            git clone $REPO_URL homelab
            cd homelab
        else
            git clone $REPO_URL .
        fi
    fi
else
    echo -e "${GREEN}Repository already present.${NC}"
fi

# Define Project Root
PROJECT_ROOT=$(pwd)
echo "Project Root: $PROJECT_ROOT"

# Final check: Ensure we are inside the homelab project folder
if [ ! -d "$PROJECT_ROOT/network" ] && [ ! -d "$PROJECT_ROOT/media-server" ]; then
    echo "Error: Script is not running from the homelab root directory."
    echo "Current directory: $PROJECT_ROOT"
    exit 1
fi

# 6. Node Selection
echo -e "${BLUE}Which node are you configuring?${NC}"
echo "1) Media Server (Media Stack, Dashboard, and Global Proxy)"
echo "2) Network (Core Services: Pi-hole, Kuma, Authelia)"
read -p "Select node (1 or 2): " choice

case $choice in
    1)
        echo -e "${BLUE}Starting Media Server setup...${NC}"
        cd "$PROJECT_ROOT/media-server"
        ./setup.sh
        echo "Booting Media Docker Stack..."
        cd arr-stack && docker compose up -d
        ;;
    2)
        echo -e "${BLUE}Starting Network setup...${NC}"
        cd "$PROJECT_ROOT/network"
        ./deploy.sh
        ;;
    *)
        echo "Invalid choice. Exiting."
        exit 1
        ;;
esac

echo -e "${GREEN}=== Homelab Deployment Complete! ===${NC}"
