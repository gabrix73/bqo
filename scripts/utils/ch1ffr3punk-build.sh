#!/bin/bash
# Ch1ffr3punk Tools - Interactive Compilation Helper
# Author: Ch1ffr3punk & BQO Project
# Date: 9 April 2026

TOOLS_DIR="/opt/ch1ffr3punk"
BIN_DIR="$HOME/.local/bin"
LOG_FILE="$HOME/.ch1ffr3punk-build.log"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Create bin directory if doesn't exist
mkdir -p "$BIN_DIR"

# Check if Go is installed
if ! command -v go &> /dev/null; then
    echo -e "${RED}ERROR: Go is not installed or not in PATH${NC}"
    echo "Make sure Go is available: /usr/local/go/bin/go"
    exit 1
fi

# Function to log
log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" >> "$LOG_FILE"
}

# Function to compile OC (Onion Courier) tools
compile_oc() {
    echo -e "${BLUE}=== Compiling OC (Onion Courier) Components ===${NC}"

    local components=(
        "ocmix-client:ocmix-client.go"
        "ocmix-GUI-client:ocmix-GUI-client.go"
        "ocmix-server:ocmix-server.go"
        "ochome-server:ochome-server.go"
        "ocsend-client:ocsend-client.go"
        "ocemail-server:ocemail-server.go"
        "ocnntp-server:ocnntp-server.go"
    )

    for component in "${components[@]}"; do
        IFS=':' read -r dir file <<< "$component"
        echo -e "${YELLOW}Building $dir...${NC}"

        if [ -d "$TOOLS_DIR/oc/$dir" ]; then
            cd "$TOOLS_DIR/oc/$dir" || continue

            if go build -ldflags "-s -w" -o "$BIN_DIR/$dir" "$file" 2>&1 | tee -a "$LOG_FILE"; then
                echo -e "${GREEN}✓ $dir compiled successfully${NC}"
                log "SUCCESS: Compiled $dir"
            else
                echo -e "${RED}✗ Failed to compile $dir${NC}"
                log "ERROR: Failed to compile $dir"
            fi
        else
            echo -e "${RED}✗ Directory $TOOLS_DIR/oc/$dir not found${NC}"
            log "ERROR: Directory $dir not found"
        fi
    done
}

# Function to compile Nike Mailer
compile_nike() {
    echo -e "${BLUE}=== Compiling Nike Mailer ===${NC}"

    if [ -d "$TOOLS_DIR/Nike/nike-client" ]; then
        cd "$TOOLS_DIR/Nike/nike-client" || return 1
        echo -e "${YELLOW}Building Nike...${NC}"

        if go build -ldflags "-s -w" -o "$BIN_DIR/Nike" Nike.go 2>&1 | tee -a "$LOG_FILE"; then
            echo -e "${GREEN}✓ Nike Mailer compiled successfully${NC}"
            log "SUCCESS: Compiled Nike Mailer"

            # Also compile server components if user wants
            read -p "Compile Nike server components (nikemail-server, tor2nym)? [y/N]: " -n 1 -r
            echo
            if [[ $REPLY =~ ^[Yy]$ ]]; then
                cd "$TOOLS_DIR/Nike/nikemail-server" 2>/dev/null && \
                    go build -ldflags "-s -w" -o "$BIN_DIR/nikemail-server" nikemail-server.go && \
                    echo -e "${GREEN}✓ nikemail-server compiled${NC}"

                cd "$TOOLS_DIR/Nike/tor2nym" 2>/dev/null && \
                    go build -ldflags "-s -w" -o "$BIN_DIR/tor2nym" tor2nym.go && \
                    echo -e "${GREEN}✓ tor2nym compiled${NC}"
            fi
        else
            echo -e "${RED}✗ Failed to compile Nike Mailer${NC}"
            log "ERROR: Failed to compile Nike Mailer"
        fi
    else
        echo -e "${RED}✗ Nike directory not found${NC}"
        log "ERROR: Nike directory not found"
    fi
}

# Function to compile MicroCrypt
compile_microcrypt() {
    echo -e "${BLUE}=== Compiling MicroCrypt ===${NC}"

    if [ -d "$TOOLS_DIR/MicroCrypt" ]; then
        cd "$TOOLS_DIR/MicroCrypt" || return 1
        echo -e "${YELLOW}Building MicroCrypt...${NC}"

        if go build -ldflags "-s -w" -o "$BIN_DIR/MicroCrypt" MicroCrypt.go 2>&1 | tee -a "$LOG_FILE"; then
            echo -e "${GREEN}✓ MicroCrypt compiled successfully${NC}"
            log "SUCCESS: Compiled MicroCrypt"
        else
            echo -e "${RED}✗ Failed to compile MicroCrypt${NC}"
            log "ERROR: Failed to compile MicroCrypt"
        fi
    else
        echo -e "${RED}✗ MicroCrypt directory not found${NC}"
        log "ERROR: MicroCrypt directory not found"
    fi
}

# Function to compile yubisigner
compile_yubisigner() {
    echo -e "${BLUE}=== Compiling yubisigner ===${NC}"

    # Check for pcscd
    if ! systemctl is-active --quiet pcscd 2>/dev/null; then
        echo -e "${YELLOW}WARNING: pcscd service is not running${NC}"
        echo "YubiKey tools require pcscd to be running"
        echo "Run: sudo systemctl start pcscd"
    fi

    if [ -d "$TOOLS_DIR/yubisigner" ]; then
        cd "$TOOLS_DIR/yubisigner" || return 1
        echo -e "${YELLOW}Building yubisigner...${NC}"

        if go build -ldflags "-s -w" -o "$BIN_DIR/yubisigner" yubisigner.go 2>&1 | tee -a "$LOG_FILE"; then
            echo -e "${GREEN}✓ yubisigner compiled successfully${NC}"
            log "SUCCESS: Compiled yubisigner"
        else
            echo -e "${RED}✗ Failed to compile yubisigner${NC}"
            log "ERROR: Failed to compile yubisigner"
        fi
    else
        echo -e "${RED}✗ yubisigner directory not found${NC}"
        log "ERROR: yubisigner directory not found"
    fi
}

# Function to compile yubicrypt
compile_yubicrypt() {
    echo -e "${BLUE}=== Compiling yubicrypt ===${NC}"

    # Check for pcscd
    if ! systemctl is-active --quiet pcscd 2>/dev/null; then
        echo -e "${YELLOW}WARNING: pcscd service is not running${NC}"
        echo "YubiKey tools require pcscd to be running"
        echo "Run: sudo systemctl start pcscd"
    fi

    if [ -d "$TOOLS_DIR/yubicrypt" ]; then
        cd "$TOOLS_DIR/yubicrypt" || return 1
        echo -e "${YELLOW}Building yubicrypt...${NC}"

        if go build -ldflags "-s -w" -o "$BIN_DIR/yubicrypt" yubicrypt.go 2>&1 | tee -a "$LOG_FILE"; then
            echo -e "${GREEN}✓ yubicrypt compiled successfully${NC}"
            log "SUCCESS: Compiled yubicrypt"
        else
            echo -e "${RED}✗ Failed to compile yubicrypt${NC}"
            log "ERROR: Failed to compile yubicrypt"
        fi
    else
        echo -e "${RED}✗ yubicrypt directory not found${NC}"
        log "ERROR: yubicrypt directory not found"
    fi
}

# Function to check compiled binaries
check_binaries() {
    echo -e "${BLUE}=== Installed Ch1ffr3punk Tools ===${NC}"

    local tools=(
        "ocmix-client"
        "ocmix-GUI-client"
        "ocmix-server"
        "ochome-server"
        "ocsend-client"
        "ocemail-server"
        "ocnntp-server"
        "Nike"
        "nikemail-server"
        "tor2nym"
        "MicroCrypt"
        "yubisigner"
        "yubicrypt"
    )

    for tool in "${tools[@]}"; do
        if [ -f "$BIN_DIR/$tool" ]; then
            local size=$(du -h "$BIN_DIR/$tool" | cut -f1)
            echo -e "${GREEN}✓ $tool${NC} ($size)"
        fi
    done

    echo ""
    echo -e "Binaries location: ${YELLOW}$BIN_DIR${NC}"
    echo -e "Log file: ${YELLOW}$LOG_FILE${NC}"
}

# Function to update tools (git pull)
update_tools() {
    echo -e "${BLUE}=== Updating Ch1ffr3punk Tools from GitHub ===${NC}"

    for repo in oc Nike MicroCrypt yubisigner yubicrypt; do
        if [ -d "$TOOLS_DIR/$repo" ]; then
            echo -e "${YELLOW}Updating $repo...${NC}"
            cd "$TOOLS_DIR/$repo" || continue

            if git pull origin main 2>&1 | tee -a "$LOG_FILE"; then
                echo -e "${GREEN}✓ $repo updated${NC}"
            else
                echo -e "${RED}✗ Failed to update $repo${NC}"
            fi
        fi
    done
}

# Function to clean binaries
clean_binaries() {
    echo -e "${BLUE}=== Cleaning Compiled Binaries ===${NC}"

    read -p "Are you sure you want to remove all compiled binaries? [y/N]: " -n 1 -r
    echo

    if [[ $REPLY =~ ^[Yy]$ ]]; then
        rm -f "$BIN_DIR/ocmix-"* \
              "$BIN_DIR/ochome-server" \
              "$BIN_DIR/ocsend-client" \
              "$BIN_DIR/ocemail-server" \
              "$BIN_DIR/ocnntp-server" \
              "$BIN_DIR/Nike" \
              "$BIN_DIR/nikemail-server" \
              "$BIN_DIR/tor2nym" \
              "$BIN_DIR/MicroCrypt" \
              "$BIN_DIR/yubisigner" \
              "$BIN_DIR/yubicrypt"

        echo -e "${GREEN}✓ All binaries removed${NC}"
        log "INFO: Cleaned all binaries"
    else
        echo "Cancelled"
    fi
}

# Main menu
show_menu() {
    clear
    echo -e "${BLUE}╔══════════════════════════════════════════════╗${NC}"
    echo -e "${BLUE}║  Ch1ffr3punk Tools - Compilation Helper     ║${NC}"
    echo -e "${BLUE}║  BQO Project - Debian 13 Trixie + Openbox   ║${NC}"
    echo -e "${BLUE}╚══════════════════════════════════════════════╝${NC}"
    echo ""
    echo "Available tools:"
    echo ""
    echo "  ${GREEN}1)${NC} OC (Onion Courier) - All components"
    echo "  ${GREEN}2)${NC} Nike Mailer"
    echo "  ${GREEN}3)${NC} MicroCrypt"
    echo "  ${GREEN}4)${NC} yubisigner"
    echo "  ${GREEN}5)${NC} yubicrypt"
    echo ""
    echo "  ${YELLOW}6)${NC} Compile ALL tools"
    echo ""
    echo "  ${BLUE}7)${NC} Check installed binaries"
    echo "  ${BLUE}8)${NC} Update tools from GitHub"
    echo "  ${BLUE}9)${NC} Clean all binaries"
    echo ""
    echo "  ${RED}0)${NC} Exit"
    echo ""
}

# Main loop
while true; do
    show_menu
    read -p "Select option: " choice

    case $choice in
        1) compile_oc ;;
        2) compile_nike ;;
        3) compile_microcrypt ;;
        4) compile_yubisigner ;;
        5) compile_yubicrypt ;;
        6)
            compile_oc
            compile_nike
            compile_microcrypt
            compile_yubisigner
            compile_yubicrypt
            ;;
        7) check_binaries ;;
        8) update_tools ;;
        9) clean_binaries ;;
        0)
            echo -e "${GREEN}Goodbye!${NC}"
            exit 0
            ;;
        *)
            echo -e "${RED}Invalid option${NC}"
            sleep 1
            ;;
    esac

    echo ""
    read -p "Press Enter to continue..."
done
