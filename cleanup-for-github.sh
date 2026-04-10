#!/bin/bash
# ============================================================================
# BQO Cleanup Script - Remove temporary and old files before GitHub upload
# ============================================================================

set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

log_info() { echo -e "${GREEN}[CLEANUP]${NC} $1"; }
log_warn() { echo -e "${YELLOW}[REMOVE]${NC} $1"; }

echo -e "${GREEN}=== BQO GitHub Cleanup ===${NC}"
echo ""
log_info "Removing old documentation files..."

# Old MD files
OLD_MD_FILES=(
    "MIGRATION_PLAN.md"
    "REPOSITORIES.md"
    "QUICK_START_DEBIAN13.md"
    "CH1FFR3PUNK_TOOLS_ANALYSIS.md"
    "CH1FFR3PUNK_INTEGRATION_COMPLETE.md"
    "DEBIAN12_MIGRATION_COMPLETE.md"
    "DEBIAN_VERSION_FIX.md"
    "MANUAL_INSTALLATIONS.md"
    "SESSION_SUMMARY_"*.md
    "README_DEBIAN12.md"
    "WEB_SERVICES_INTEGRATION.md"
    "ADDITIONAL_SERVICES_"*.md
    "WALLPAPER_SETUP.md"
    "SHARED_DIRECTORY.md"
    "SHARED_DIRECTORY_SUMMARY.md"
    "CLIPBOARD_COPY_PASTE.md"
    "CLIPBOARD_QUICK_START.md"
)

for file in "${OLD_MD_FILES[@]}"; do
    if ls $file 2>/dev/null; then
        rm -f $file
        log_warn "Removed: $file"
    fi
done

# Temporary scripts
TEMP_SCRIPTS=(
    "check-all-packages.sh"
    "monitor-build.sh"
    "clean_docker.sh"
)

for script in "${TEMP_SCRIPTS[@]}"; do
    if [ -f "$script" ]; then
        rm -f "$script"
        log_warn "Removed: $script"
    fi
done

# Build logs
if ls *.log 2>/dev/null; then
    rm -f *.log
    log_warn "Removed: *.log files"
fi

if ls build-*.log 2>/dev/null; then
    rm -f build-*.log
    log_warn "Removed: build log files"
fi

# Old Dockerfile (Kali-based)
if [ -f "Dockerfile" ] && [ -f "Dockerfile.debian12" ]; then
    log_warn "Found old Dockerfile (Kali). Keep for reference? (y/N)"
    read -r response
    if [[ ! "$response" =~ ^[Yy]$ ]]; then
        rm -f Dockerfile
        log_warn "Removed: Dockerfile (old Kali version)"
    fi
fi

# Old launcher scripts
if [ -f "run-bqo.sh" ]; then
    log_info "Keeping run-bqo.sh (may be useful for CLI-only mode)"
fi

if [ -f "run-bqo-persistent.sh" ]; then
    log_warn "run-bqo-persistent.sh is superseded by bqo-launcher.sh. Remove? (y/N)"
    read -r response
    if [[ "$response" =~ ^[Yy]$ ]]; then
        rm -f run-bqo-persistent.sh
        log_warn "Removed: run-bqo-persistent.sh"
    fi
fi

echo ""
log_info "Cleanup complete!"
echo ""
log_info "Files ready for GitHub:"
echo "  ✓ README.md (new comprehensive docs)"
echo "  ✓ build.sh (clean build with --no-cache)"
echo "  ✓ bqo-launcher.sh (main launcher)"
echo "  ✓ Dockerfile.debian12 (Debian 12 image)"
echo "  ✓ LICENSE (MIT)"
echo "  ✓ .gitignore (excludes sensitive/temp files)"
echo ""
log_info "Next steps:"
echo "  1. Review files with: git status"
echo "  2. Initialize repo: git init"
echo "  3. Add files: git add ."
echo "  4. Commit: git commit -m 'Initial commit: BQO privacy workstation'"
echo "  5. Add remote: git remote add origin https://github.com/USERNAME/bqo.git"
echo "  6. Push: git push -u origin main"
echo ""
