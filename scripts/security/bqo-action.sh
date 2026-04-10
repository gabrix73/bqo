#!/bin/bash
# ============================================================================
# BQO Action Script - Encryption, Signing, Wiping, Metadata
# Supports single and multiple file arguments
# ============================================================================

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

log_info() { echo -e "${CYAN}[INFO]${NC} $1"; }
log_ok() { echo -e "${GREEN}[OK]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }

KEYS_DIR="${HOME}/.bqo_keys"
KEY_FILE="${KEYS_DIR}/key.txt"
PUBKEY_FILE="${KEYS_DIR}/pubkey.txt"

ACTION="${1:-help}"
shift 2>/dev/null || true
TARGETS=("$@")

check_keys() {
    if [[ ! -f "$KEY_FILE" ]]; then
        log_error "No encryption keys found!"
        echo "Run: bqo-action keygen"
        return 1
    fi
    return 0
}

do_keygen() {
    log_info "Generating age encryption keypair..."
    mkdir -p "$KEYS_DIR/recipients"
    chmod 700 "$KEYS_DIR"
    if [[ -f "$KEY_FILE" ]]; then
        log_warn "Keys already exist!"
        read -p "Overwrite? (y/N): " confirm
        [[ "$confirm" != "y" && "$confirm" != "Y" ]] && return 1
    fi
    age-keygen 2>/dev/null | tee "$KEY_FILE"
    grep "public key:" "$KEY_FILE" | cut -d: -f2 | tr -d ' ' > "$PUBKEY_FILE"
    chmod 600 "$KEY_FILE"
    chmod 644 "$PUBKEY_FILE"
    log_ok "Keys generated!"
    echo "Private key: $KEY_FILE"
    echo "Public key:  $(cat "$PUBKEY_FILE")"
}

do_encrypt() {
    check_keys || return 1
    local pubkey=$(cat "$PUBKEY_FILE")
    for file in "${TARGETS[@]}"; do
        [[ ! -f "$file" ]] && { log_error "File not found: $file"; continue; }
        local outfile="${file}.age"
        log_info "Encrypting: $file"
        if age -r "$pubkey" -o "$outfile" "$file"; then
            log_ok "Encrypted: $outfile"
            shred -vfuz -n 3 "$file" 2>&1 || rm -f "$file"
            log_ok "Original wiped"
        else
            log_error "Encryption failed: $file"
        fi
    done
}

do_decrypt() {
    check_keys || return 1
    for file in "${TARGETS[@]}"; do
        [[ ! -f "$file" ]] && { log_error "File not found: $file"; continue; }
        local outfile="${file%.age}"
        [[ "$outfile" == "$file" ]] && outfile="${file}.decrypted"
        log_info "Decrypting: $file"
        if age -d -i "$KEY_FILE" -o "$outfile" "$file"; then
            log_ok "Decrypted: $outfile"
        else
            log_error "Decryption failed: $file"
        fi
    done
}

do_sign() {
    for file in "${TARGETS[@]}"; do
        [[ ! -f "$file" ]] && { log_error "File not found: $file"; continue; }
        local hash=$(sha256sum "$file" | cut -d' ' -f1)
        echo "$hash  $(basename "$file")" > "${file}.sig"
        log_ok "Signed: $file → $hash"
    done
}

do_verify() {
    for sigfile in "${TARGETS[@]}"; do
        [[ ! -f "$sigfile" ]] && { log_error "Not found: $sigfile"; continue; }
        local file="${sigfile%.sig}"
        [[ ! -f "$file" ]] && { log_error "Original not found: $file"; continue; }
        local stored=$(cut -d' ' -f1 "$sigfile")
        local current=$(sha256sum "$file" | cut -d' ' -f1)
        if [[ "$stored" == "$current" ]]; then
            log_ok "VALID: $file"
        else
            log_error "INVALID: $file"
        fi
    done
}

do_wipe() {
    local count=${#TARGETS[@]}
    [[ $count -eq 0 ]] && { log_error "No files specified"; return 1; }
    log_warn "PERMANENTLY destroying $count file(s):"
    for f in "${TARGETS[@]}"; do echo "  - $f"; done
    read -p "Continue? (y/N): " confirm
    [[ "$confirm" != "y" && "$confirm" != "Y" ]] && return 1
    for file in "${TARGETS[@]}"; do
        [[ ! -f "$file" ]] && { log_error "Not found: $file"; continue; }
        shred -vfuz -n 3 "$file" 2>&1 || rm -f "$file"
        log_ok "Destroyed: $file"
    done
}

do_wipe_dir() {
    for dir in "${TARGETS[@]}"; do
        [[ ! -d "$dir" ]] && { log_error "Not a directory: $dir"; continue; }
        log_warn "PERMANENTLY destroying: $dir"
        read -p "Continue? (y/N): " confirm
        [[ "$confirm" != "y" && "$confirm" != "Y" ]] && continue
        find "$dir" -type f -exec shred -fuz -n 3 {} \; 2>/dev/null
        rm -rf "$dir"
        log_ok "Destroyed: $dir"
    done
}

do_encrypt_dir() {
    check_keys || return 1
    local pubkey=$(cat "$PUBKEY_FILE")
    for dir in "${TARGETS[@]}"; do
        [[ ! -d "$dir" ]] && { log_error "Not a directory: $dir"; continue; }
        local tarfile="${dir}.tar"
        local outfile="${dir}.tar.age"
        log_info "Encrypting directory: $dir"
        tar -cf "$tarfile" -C "$(dirname "$dir")" "$(basename "$dir")"
        if age -r "$pubkey" -o "$outfile" "$tarfile"; then
            rm -f "$tarfile"
            log_ok "Encrypted: $outfile"
            find "$dir" -type f -exec shred -fuz -n 3 {} \; 2>/dev/null
            rm -rf "$dir"
            log_ok "Original wiped"
        else
            rm -f "$tarfile"
            log_error "Encryption failed: $dir"
        fi
    done
}

do_decrypt_dir() {
    check_keys || return 1
    for file in "${TARGETS[@]}"; do
        [[ ! -f "$file" ]] && { log_error "Not found: $file"; continue; }
        local tarfile="${file%.age}"
        log_info "Decrypting: $file"
        if age -d -i "$KEY_FILE" -o "$tarfile" "$file"; then
            tar -xf "$tarfile" -C "$(dirname "$file")"
            rm -f "$tarfile"
            log_ok "Extracted to: $(dirname "$file")"
        else
            log_error "Decryption failed: $file"
        fi
    done
}

do_strip_meta() {
    if ! command -v mat2 &>/dev/null; then
        log_error "mat2 not installed!"
        return 1
    fi
    for file in "${TARGETS[@]}"; do
        [[ ! -f "$file" ]] && { log_error "Not found: $file"; continue; }
        log_info "Stripping metadata: $file"
        if mat2 "$file" 2>&1; then
            log_ok "Cleaned: $file"
            local ext="${file##*.}"
            local base="${file%.*}"
            local cleaned="${base}.cleaned.${ext}"
            [[ -f "$cleaned" ]] && log_info "Clean copy: $cleaned"
        else
            log_error "Failed: $file"
        fi
    done
}

do_checksums() {
    local output=""
    for file in "${TARGETS[@]}"; do
        [[ ! -f "$file" ]] && continue
        local sha=$(sha256sum "$file" | cut -d' ' -f1)
        local md5=$(md5sum "$file" | cut -d' ' -f1)
        local name=$(basename "$file")
        output+="📄 ${name}\nSHA256: ${sha}\nMD5:    ${md5}\n\n"
        echo "📄 $name"
        echo "  SHA256: $sha"
        echo "  MD5:    $md5"
        echo ""
    done
    if command -v zenity &>/dev/null && [[ -n "$DISPLAY" ]]; then
        echo -e "$output" | zenity --text-info --title="BQO Checksums" --width=620 --height=400 2>/dev/null &
    fi
}

do_hash_compare() {
    if [[ ${#TARGETS[@]} -ne 2 ]]; then
        log_error "Hash compare needs exactly 2 files (got ${#TARGETS[@]})"
        return 1
    fi
    local file1="${TARGETS[0]}" file2="${TARGETS[1]}"
    [[ ! -f "$file1" ]] && { log_error "Not found: $file1"; return 1; }
    [[ ! -f "$file2" ]] && { log_error "Not found: $file2"; return 1; }
    local h1=$(sha256sum "$file1" | cut -d' ' -f1)
    local h2=$(sha256sum "$file2" | cut -d' ' -f1)
    echo "File 1: $(basename "$file1")"
    echo "  SHA256: $h1"
    echo "File 2: $(basename "$file2")"
    echo "  SHA256: $h2"
    echo ""
    if [[ "$h1" == "$h2" ]]; then
        log_ok "✅ Files are IDENTICAL"
        command -v zenity &>/dev/null && zenity --info --text="✅ IDENTICAL\n\n$h1" --title="BQO Hash Compare" 2>/dev/null &
    else
        log_error "❌ Files are DIFFERENT"
        command -v zenity &>/dev/null && zenity --warning --text="❌ DIFFERENT\n\n$h1\nvs\n$h2" --title="BQO Hash Compare" 2>/dev/null &
    fi
}

do_combine_encrypt() {
    check_keys || return 1
    local pubkey=$(cat "$PUBKEY_FILE")
    [[ ${#TARGETS[@]} -lt 2 ]] && { log_error "Need at least 2 files"; return 1; }
    local ts=$(date +%Y%m%d_%H%M%S)
    local archive="/tmp/bqo_combined_${ts}.tar"
    local encrypted="${PWD}/combined_${ts}.tar.age"
    if command -v zenity &>/dev/null && [[ -n "$DISPLAY" ]]; then
        encrypted=$(zenity --file-selection --save --confirm-overwrite \
            --filename="combined_${ts}.tar.age" \
            --title="Save encrypted archive..." 2>/dev/null) || encrypted="${PWD}/combined_${ts}.tar.age"
    fi
    log_info "Combining ${#TARGETS[@]} files..."
    tar -cf "$archive" "${TARGETS[@]}" 2>&1
    if age -r "$pubkey" -o "$encrypted" "$archive"; then
        rm -f "$archive"
        log_ok "Created: $encrypted"
        read -p "Wipe originals? (y/N): " confirm
        if [[ "$confirm" == "y" || "$confirm" == "Y" ]]; then
            for file in "${TARGETS[@]}"; do
                shred -fuz -n 3 "$file" 2>&1 || rm -f "$file"
            done
            log_ok "Originals wiped"
        fi
    else
        rm -f "$archive"
        log_error "Encryption failed"
    fi
}

case "$ACTION" in
    keygen)          do_keygen ;;
    encrypt)         do_encrypt ;;
    decrypt)         do_decrypt ;;
    sign)            do_sign ;;
    verify)          do_verify ;;
    wipe)            do_wipe ;;
    wipe-dir)        do_wipe_dir ;;
    encrypt-dir)     do_encrypt_dir ;;
    decrypt-dir)     do_decrypt_dir ;;
    strip-meta)      do_strip_meta ;;
    checksums)       do_checksums ;;
    hash-compare)    do_hash_compare ;;
    combine-encrypt) do_combine_encrypt ;;
    *)
        echo "BQO Action - Encryption & Security Tools"
        echo ""
        echo "Usage: bqo-action <command> [file(s)...]"
        echo ""
        echo "Crypto:      keygen | encrypt | decrypt | encrypt-dir | decrypt-dir | combine-encrypt"
        echo "Signing:     sign | verify"
        echo "Hashing:     checksums | hash-compare"
        echo "Privacy:     strip-meta"
        echo "Destruction: wipe | wipe-dir"
        ;;
esac

echo ""
echo "Press Enter to close..."
read -r
