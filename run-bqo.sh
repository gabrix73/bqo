#!/bin/bash
# BQO Container Launcher with Shared Directory
# Run this script to start BQO with proper volume mounting

set -e

# Configuration
BQO_IMAGE="bqo:debian12"
SHARED_DIR="$HOME/.bqo_data"
KEYS_DIR="$HOME/.bqo_keys"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}=== BQO Container Launcher (CLI Mode) ===${NC}"
echo ""
echo -e "${YELLOW}WARNING: This script shares the host's X display (no isolation)${NC}"
echo -e "${YELLOW}For proper GUI isolation, use: ./bqo-launcher.sh --gui${NC}"
echo ""

# Create shared directories if they don't exist
if [ ! -d "$SHARED_DIR" ]; then
    echo -e "${YELLOW}Creating shared data directory: $SHARED_DIR${NC}"
    mkdir -p "$SHARED_DIR"
    chmod 755 "$SHARED_DIR"
fi

if [ ! -d "$KEYS_DIR" ]; then
    echo -e "${YELLOW}Creating keys directory: $KEYS_DIR${NC}"
    mkdir -p "$KEYS_DIR/recipients"
    chmod 700 "$KEYS_DIR"
    chmod 700 "$KEYS_DIR/recipients"
fi

# Check if image exists
if ! docker image inspect "$BQO_IMAGE" &>/dev/null; then
    echo -e "${RED}Error: Docker image '$BQO_IMAGE' not found${NC}"
    echo -e "${YELLOW}Build the image first with:${NC}"
    echo -e "  cd /home/gabriel1/bqo"
    echo -e "  docker build --network=host -t bqo:debian12 -f Dockerfile.debian12 ."
    exit 1
fi

echo -e "${GREEN}Shared directories:${NC}"
echo -e "  Data:  $SHARED_DIR → /home/bqo/shared_exchange"
echo -e "  Keys:  $KEYS_DIR → /home/bqo/.bqo_keys"
echo ""

# Enable X11 forwarding for clipboard
echo -e "${GREEN}Enabling X11 access for clipboard support...${NC}"
xhost +local:docker >/dev/null 2>&1 || echo -e "${YELLOW}Warning: xhost not available, clipboard may not work${NC}"

echo -e "${GREEN}Starting BQO container...${NC}"
echo ""

# Run container with proper volume mounts
docker run -it --rm \
    --name bqo-container \
    --hostname bqo-workstation \
    --network=host \
    --privileged \
    --cap-add=NET_ADMIN \
    --cap-add=SYS_ADMIN \
    -e DISPLAY="$DISPLAY" \
    -v /tmp/.X11-unix:/tmp/.X11-unix:rw \
    -v "$HOME/.Xauthority:/home/bqo/.Xauthority:ro" \
    -v "$SHARED_DIR:/home/bqo/shared_exchange:rw" \
    -v "$KEYS_DIR:/home/bqo/.bqo_keys:rw" \
    "$BQO_IMAGE" \
    /bin/bash

echo ""
echo -e "${GREEN}BQO container stopped.${NC}"

# Revoke X11 access
echo -e "${GREEN}Revoking X11 access...${NC}"
xhost -local:docker >/dev/null 2>&1 || true

echo -e "${YELLOW}Note: Shared data persists in $SHARED_DIR${NC}"
