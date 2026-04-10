#!/bin/bash
# ============================================================================
# BQO Build Script - Clean Build with No Cache
# ============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
IMAGE_NAME="bqo:debian12"
DOCKERFILE="Dockerfile.debian12"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

log_info() { echo -e "${BLUE}[INFO]${NC} $1"; }
log_ok() { echo -e "${GREEN}[OK]${NC} $1"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }

show_banner() {
    echo -e "${CYAN}"
    cat << 'EOF'
  ____   ___    ___  
 | __ ) / _ \  / _ \ 
 |  _ \| | | || | | |
 | |_) | |_| || |_| |
 |____/ \__\_\ \___/ 
                     
 BQO - Boîte Qui Oublie
 Clean Build Script
 
EOF
    echo -e "${NC}"
}

show_banner

if ! command -v docker &>/dev/null; then
    log_error "Docker not found. Please install Docker first."
    exit 1
fi

log_info "Building BQO Docker image..."
log_info "Image: $IMAGE_NAME"
log_info "Dockerfile: $DOCKERFILE"
log_warn "Using --no-cache for clean build (this will take time)"
echo ""

cd "$SCRIPT_DIR"

START_TIME=$(date +%s)

if docker build --network=host --no-cache -t "$IMAGE_NAME" -f "$DOCKERFILE" .; then
    END_TIME=$(date +%s)
    DURATION=$((END_TIME - START_TIME))
    MINUTES=$((DURATION / 60))
    SECONDS=$((DURATION % 60))
    
    echo ""
    log_ok "Build completed successfully!"
    log_info "Build time: ${MINUTES}m ${SECONDS}s"
    
    IMAGE_SIZE=$(docker image inspect "$IMAGE_NAME" --format='{{.Size}}' | awk '{printf "%.2f GB", $1/1024/1024/1024}')
    log_info "Image size: $IMAGE_SIZE"
    
    echo ""
    log_ok "Ready to launch!"
    echo ""
    echo "Usage:"
    echo "  ./bqo-launcher.sh --gui        # Launch with desktop"
    echo "  ./bqo-launcher.sh --cli        # Launch terminal only"
    echo "  ./bqo-launcher.sh --help       # Show all options"
    echo ""
else
    log_error "Build failed!"
    exit 1
fi
