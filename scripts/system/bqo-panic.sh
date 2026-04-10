#!/bin/bash
# ============================================================================
# BQO PANIC - Emergency Data Destruction
# ============================================================================
#
# ██████╗  █████╗ ███╗   ██╗██╗ ██████╗
# ██╔══██╗██╔══██╗████╗  ██║██║██╔════╝
# ██████╔╝███████║██╔██╗ ██║██║██║     
# ██╔═══╝ ██╔══██║██║╚██╗██║██║██║     
# ██║     ██║  ██║██║ ╚████║██║╚██████╗
# ╚═╝     ╚═╝  ╚═╝╚═╝  ╚═══╝╚═╝ ╚═════╝
#
# ============================================================================
# ⚠️  WARNING - DISCLAIMER ⚠️
# ============================================================================
#
# THIS SCRIPT WILL PERMANENTLY AND IRREVERSIBLY DESTROY:
#
#   • All encryption keys (age, GPG)
#   • All configuration files
#   • All browser data and history
#   • All shared files
#   • All VPN configurations
#   • All cached data
#   • Shell history
#   • Everything in ~/.bqo_data on the HOST
#
# THIS ACTION CANNOT BE UNDONE.
#
# The data will be overwritten with random data before deletion to prevent
# forensic recovery. This is designed for emergency situations where you
# need to ensure no sensitive data remains.
#
# BY RUNNING THIS SCRIPT, YOU ACKNOWLEDGE THAT:
#   1. All your BQO data will be permanently destroyed
#   2. This action is immediate and irreversible
#   3. You have saved any data you need elsewhere
#   4. You understand the consequences
#
# ============================================================================

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'
BOLD='\033[1m'

log_panic() { echo -e "${RED}[PANIC]${NC} $1"; }
log_wipe() { echo -e "${YELLOW}[WIPE]${NC} $1"; }
log_ok() { echo -e "${GREEN}[DONE]${NC} $1"; }

# Get host data directory from environment (set by launcher)
HOST_DATA_DIR="${BQO_DATA_HOST:-}"

clear
echo -e "${RED}"
cat << 'EOF'
  ██████╗  █████╗ ███╗   ██╗██╗ ██████╗
  ██╔══██╗██╔══██╗████╗  ██║██║██╔════╝
  ██████╔╝███████║██╔██╗ ██║██║██║     
  ██╔═══╝ ██╔══██║██║╚██╗██║██║██║     
  ██║     ██║  ██║██║ ╚████║██║╚██████╗
  ╚═╝     ╚═╝  ╚═╝╚═╝  ╚═══╝╚═╝ ╚═════╝
                                        
  EMERGENCY DATA DESTRUCTION
EOF
echo -e "${NC}"

echo ""
echo -e "${BOLD}${RED}╔══════════════════════════════════════════════════════════════╗${NC}"
echo -e "${BOLD}${RED}║                    ⚠️  FINAL WARNING ⚠️                        ║${NC}"
echo -e "${BOLD}${RED}╠══════════════════════════════════════════════════════════════╣${NC}"
echo -e "${BOLD}${RED}║                                                              ║${NC}"
echo -e "${BOLD}${RED}║  This will PERMANENTLY DESTROY all BQO data:                 ║${NC}"
echo -e "${BOLD}${RED}║                                                              ║${NC}"
echo -e "${BOLD}${RED}║    • Encryption keys (age, GPG)                              ║${NC}"
echo -e "${BOLD}${RED}║    • All configurations                                      ║${NC}"
echo -e "${BOLD}${RED}║    • Browser data & history                                  ║${NC}"
echo -e "${BOLD}${RED}║    • Shared files                                            ║${NC}"
echo -e "${BOLD}${RED}║    • VPN configurations                                      ║${NC}"
echo -e "${BOLD}${RED}║    • ALL persistent data on HOST                             ║${NC}"
echo -e "${BOLD}${RED}║                                                              ║${NC}"
echo -e "${BOLD}${RED}║  THIS CANNOT BE UNDONE!                                      ║${NC}"
echo -e "${BOLD}${RED}║                                                              ║${NC}"
echo -e "${BOLD}${RED}╚══════════════════════════════════════════════════════════════╝${NC}"
echo ""

# Confirmation
echo -e "${YELLOW}To confirm destruction, type exactly: ${BOLD}DESTROY ALL DATA${NC}"
echo ""
read -p "Confirmation: " confirm

if [[ "$confirm" != "DESTROY ALL DATA" ]]; then
    echo ""
    echo -e "${GREEN}PANIC cancelled. No data was destroyed.${NC}"
    echo ""
    echo "Press Enter to exit..."
    read -r
    exit 0
fi

echo ""
log_panic "INITIATING DATA DESTRUCTION..."
echo ""

# Secure wipe function
secure_wipe() {
    local target="$1"
    local name="$2"
    
    if [[ -e "$target" ]]; then
        log_wipe "Destroying: $name"
        
        if [[ -d "$target" ]]; then
            # Overwrite all files in directory
            find "$target" -type f -exec shred -vfuz -n 3 {} \; 2>/dev/null || \
            find "$target" -type f -exec dd if=/dev/urandom of={} bs=4096 count=10 conv=notrunc 2>/dev/null \; || true
            rm -rf "$target" 2>/dev/null || true
        else
            # Single file
            shred -vfuz -n 3 "$target" 2>/dev/null || \
            (dd if=/dev/urandom of="$target" bs=4096 count=10 conv=notrunc 2>/dev/null && rm -f "$target") || \
            rm -f "$target" 2>/dev/null || true
        fi
        
        log_ok "$name destroyed"
    fi
}

# ============================================================================
# WIPE CONTAINER DATA
# ============================================================================
log_panic "Phase 1: Wiping container data..."

secure_wipe "/home/bqo/.bqo_keys" "Encryption keys"
secure_wipe "/home/bqo/.gnupg" "GPG keys"
secure_wipe "/home/bqo/.awg" "VPN configurations"
secure_wipe "/home/bqo/shared_exchange" "Shared files"
secure_wipe "/home/bqo/.config" "Configuration files"
secure_wipe "/home/bqo/.local" "Local data"
secure_wipe "/home/bqo/.cache" "Cache"
secure_wipe "/home/bqo/Desktop" "Desktop"
secure_wipe "/home/bqo/.bash_history" "Bash history"
secure_wipe "/home/bqo/.zsh_history" "Zsh history"
secure_wipe "/home/bqo/.tor-browser" "Tor Browser data"
secure_wipe "/home/bqo/.mozilla" "Mozilla data"

# Clear environment
unset HISTFILE
history -c 2>/dev/null || true

# ============================================================================
# NOTIFY USER ABOUT HOST DATA
# ============================================================================
echo ""
log_panic "Phase 2: Container data destroyed"
echo ""

if [[ -n "$HOST_DATA_DIR" ]]; then
    echo -e "${YELLOW}═══════════════════════════════════════════════════════════════${NC}"
    echo -e "${YELLOW}  HOST DATA LOCATION: ${BOLD}$HOST_DATA_DIR${NC}"
    echo -e "${YELLOW}═══════════════════════════════════════════════════════════════${NC}"
    echo ""
    echo -e "${RED}To complete destruction, run on your HOST:${NC}"
    echo ""
    echo -e "  ${BOLD}rm -rf $HOST_DATA_DIR${NC}"
    echo ""
    echo -e "Or for secure deletion:"
    echo ""
    echo -e "  ${BOLD}find $HOST_DATA_DIR -type f -exec shred -vfuz {} \\;${NC}"
    echo -e "  ${BOLD}rm -rf $HOST_DATA_DIR${NC}"
    echo ""
else
    echo -e "${YELLOW}Run on HOST to complete: ${BOLD}rm -rf ~/.bqo_data${NC}"
fi

echo ""
echo -e "${RED}═══════════════════════════════════════════════════════════════${NC}"
echo -e "${RED}  CONTAINER DATA DESTROYED - EXIT AND DELETE HOST DATA${NC}"
echo -e "${RED}═══════════════════════════════════════════════════════════════${NC}"
echo ""

echo "Press Enter to exit container..."
read -r

exit 0
