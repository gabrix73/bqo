#!/bin/bash
# ============================================================================
# BQO Launcher for Linux - With Full Persistence
# ============================================================================
# All data persists in ~/.bqo_data until PANIC is triggered
# ============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BQO_IMAGE="${BQO_IMAGE:-bqo:debian12}"
BQO_NAME="${BQO_NAME:-bqo}"
DISPLAY_NUM="${DISPLAY_NUM:-1}"
XEPHYR_SIZE="${XEPHYR_SIZE:-1280x800}"

# Persistent data directory (ALL user data lives here)
BQO_DATA_DIR="${HOME}/.bqo_data"

MODE="gui"
BUILD=false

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
                     
 Boîte Qui Oublie - Linux Launcher
 
 ⚠️  All data persists until PANIC
EOF
    echo -e "${NC}"
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --cli) MODE="cli"; shift ;;
        --gui) MODE="gui"; shift ;;
        --build) BUILD=true; shift ;;
        --name) BQO_NAME="$2"; shift 2 ;;
        --size) XEPHYR_SIZE="$2"; shift 2 ;;
        --reset)
            log_warn "This will DELETE all BQO data!"
            read -p "Are you sure? Type 'YES' to confirm: " confirm
            if [[ "$confirm" == "YES" ]]; then
                rm -rf "$BQO_DATA_DIR"
                log_ok "BQO data wiped"
            fi
            exit 0
            ;;
        --help|-h)
            echo "Usage: $0 [options]"
            echo ""
            echo "Options:"
            echo "  --cli       Start in CLI mode"
            echo "  --gui       Start in GUI mode with Xephyr (default)"
            echo "  --build     Build image before running"
            echo "  --name <n>  Container name (default: bqo)"
            echo "  --size WxH  Xephyr window size (default: 1280x800)"
            echo "  --reset     Wipe all BQO data (same as PANIC)"
            echo ""
            echo "Data location: $BQO_DATA_DIR"
            exit 0
            ;;
        *) log_error "Unknown option: $1"; exit 1 ;;
    esac
done

show_banner

if ! command -v docker &>/dev/null; then
    log_error "Docker not found. Please install Docker."
    exit 1
fi

if [[ "$BUILD" == "true" ]] || ! docker image inspect "$BQO_IMAGE" &>/dev/null; then
    log_info "Building BQO Debian 12 image..."
    cd "$SCRIPT_DIR"
    docker build --network=host -t "$BQO_IMAGE" -f Dockerfile.debian12 .
    log_ok "Image built"
fi

if [[ "$MODE" == "gui" ]] && ! command -v Xephyr &>/dev/null; then
    log_warn "Xephyr not found. Install with: sudo pacman -S xorg-server-xephyr"
    log_info "Falling back to CLI mode"
    MODE="cli"
fi

# Create persistent data directory with proper structure
if [[ ! -d "$BQO_DATA_DIR" ]]; then
    log_info "Creating persistent data directory..."
    mkdir -p "$BQO_DATA_DIR"/{.config,.local,.cache,.gnupg,.bqo_keys/recipients,shared_exchange,.awg,Desktop}
    chmod 700 "$BQO_DATA_DIR"/.gnupg "$BQO_DATA_DIR"/.bqo_keys "$BQO_DATA_DIR"/.awg
    chmod 777 "$BQO_DATA_DIR"/shared_exchange
    chmod 755 "$BQO_DATA_DIR"/Desktop
    log_ok "Data directory created: $BQO_DATA_DIR"
    FIRST_RUN=true
else
    FIRST_RUN=false
    # Ensure shared_exchange exists with correct permissions
    mkdir -p "$BQO_DATA_DIR"/shared_exchange
    chmod 777 "$BQO_DATA_DIR"/shared_exchange
fi

# Create/update symlink in Desktop (must be done each time as Desktop is mounted)
mkdir -p "$BQO_DATA_DIR/Desktop"
rm -f "$BQO_DATA_DIR/Desktop/shared_exchange" 2>/dev/null || true
ln -sf /home/bqo/shared_exchange "$BQO_DATA_DIR/Desktop/shared_exchange"

# Check if Thunar config exists (indicator that configs are initialized)
if [[ ! -f "$BQO_DATA_DIR/.config/Thunar/uca.xml" ]]; then
    log_info "Initializing configuration files from container..."
    
    # Run container once to copy default configs
    docker run --rm \
        -v "${BQO_DATA_DIR}/.config:/mnt/host_config:rw" \
        -v "${BQO_DATA_DIR}/.local:/mnt/host_local:rw" \
        "$BQO_IMAGE" bash -c '
            cp -rn /home/bqo/.config/* /mnt/host_config/ 2>/dev/null || true
            cp -rn /home/bqo/.local/* /mnt/host_local/ 2>/dev/null || true
            chmod -R 755 /mnt/host_config 2>/dev/null || true
            chmod -R 755 /mnt/host_local 2>/dev/null || true
            echo "Configuration initialized"
        '
    
    log_ok "Configuration files initialized"
fi

docker rm -f "$BQO_NAME" &>/dev/null || true

XEPHYR_PID=""
if [[ "$MODE" == "gui" ]]; then
    log_info "Starting isolated Xephyr window on :${DISPLAY_NUM}..."
    pkill -f "Xephyr :${DISPLAY_NUM}" 2>/dev/null || true
    sleep 0.5

    # Launch Xephyr in isolated mode (detached window)
    # -ac: disable access control (allows container to connect)
    # -br: black background
    # -noreset: keep running when clients disconnect
    # -resizeable: allow window resize
    Xephyr ":${DISPLAY_NUM}" \
        -screen "$XEPHYR_SIZE" \
        -resizeable \
        -br \
        -title "BQO Desktop (Isolated)" \
        -ac \
        -noreset &
    XEPHYR_PID=$!

    # Wait for Xephyr to be ready
    for i in {1..20}; do
        if DISPLAY=":${DISPLAY_NUM}" xdpyinfo &>/dev/null; then
            log_ok "Xephyr ready on :${DISPLAY_NUM}"
            break
        fi
        sleep 0.5
    done

    if ! DISPLAY=":${DISPLAY_NUM}" xdpyinfo &>/dev/null; then
        log_error "Xephyr failed to start"
        exit 1
    fi
fi

DOCKER_ARGS=(
    "run" "-it" "--rm"
    "--name" "$BQO_NAME"
    "--hostname" "bqo"
    "--network=host"
    "--cap-add=NET_ADMIN"
    "--cap-add=NET_RAW"
    "--device=/dev/net/tun"
    "-v" "${BQO_DATA_DIR}/.config:/home/bqo/.config:rw"
    "-v" "${BQO_DATA_DIR}/.local:/home/bqo/.local:rw"
    "-v" "${BQO_DATA_DIR}/.cache:/home/bqo/.cache:rw"
    "-v" "${BQO_DATA_DIR}/.gnupg:/home/bqo/.gnupg:rw"
    "-v" "${BQO_DATA_DIR}/.bqo_keys:/home/bqo/.bqo_keys:rw"
    "-v" "${BQO_DATA_DIR}/.awg:/home/bqo/.awg:rw"
    "-v" "${BQO_DATA_DIR}/shared_exchange:/home/bqo/shared_exchange:rw"
    "-v" "${BQO_DATA_DIR}/Desktop:/home/bqo/Desktop:rw"
    "-e" "BQO_DATA_HOST=${BQO_DATA_DIR}"
)

if [[ "$MODE" == "gui" ]]; then
    DOCKER_ARGS+=(
        "-v" "/tmp/.X11-unix:/tmp/.X11-unix:rw"
        "-e" "DISPLAY=:${DISPLAY_NUM}"
    )
    [[ -d /dev/bus/usb ]] && DOCKER_ARGS+=("--device=/dev/bus/usb" "-v" "/dev/bus/usb:/dev/bus/usb:rw")
fi

DOCKER_ARGS+=("$BQO_IMAGE")
[[ "$MODE" == "gui" ]] && DOCKER_ARGS+=("/home/bqo/bin/startx-bqo.sh") || DOCKER_ARGS+=("/bin/bash")

echo ""
log_info "Starting BQO in ${MODE^^} mode..."
echo "  Data: $BQO_DATA_DIR"
echo ""
log_warn "Use PANIC (inside BQO) or --reset to wipe all data"
echo ""

docker "${DOCKER_ARGS[@]}"

[[ -n "$XEPHYR_PID" ]] && kill "$XEPHYR_PID" 2>/dev/null || true
log_ok "BQO session ended"
