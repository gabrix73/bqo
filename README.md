# BQO - Boîte Qui Oublie

**Privacy-focused, security-hardened portable workstation with panic button and zero data retention**

BQO is a fully isolated, privacy-focused Docker container providing a complete desktop environment with military-grade encryption tools, anonymous networking, and instant data destruction capabilities.

---

## Features

###Core Philosophy
- **Data Persistence Until Panic** - All data persists in `~/.bqo_data` until the panic button is triggered
- **Instant Data Destruction** - Single command wipes all traces (panic button)
- **Complete Isolation** - Runs in Xephyr nested X server (detached window)
- **Cross-Platform** - Docker ensures portability across Linux, macOS, and Windows

### Security & Privacy Stack

#### Cryptographic Tools (CH1FFR3PUNK Suite)
- **Age** - Modern file encryption (alternative to GPG)
- **GnuPG** - PGP encryption and signing
- **Tomb** - Encrypted storage containers
- **Secure-delete** - Military-grade file shredding
- **MAT2** - Metadata removal from files
- **ExifTool** - EXIF metadata analysis and removal
- **ImageMagick** - Image manipulation with privacy focus

#### Anonymous Networking
- **AmneziaWG** - Stealth VPN with obfuscation (custom WireGuard)
- **Tor** - The Onion Router with Torsocks
- **DNSCrypt** - Encrypted DNS queries (port 5353 with iptables redirect)
- **Proxychains4** - Force applications through proxies
- **Privoxy** - Non-caching web proxy
- **SSHuttle** - VPN over SSH

#### Privacy Applications
- **OnionShare** - Anonymous file sharing over Tor
- **Hexchat** - IRC client
- **Gajim** - XMPP/Jabber client with OMEMO encryption

#### Security Tools
- **Nmap** - Network scanner
- **Wireshark/Tshark** - Packet analysis
- **Tcpdump** - Network traffic capture
- **Netcat** - Network swiss army knife
- **Socat** - Advanced relay
- **UFW** - Uncomplicated Firewall
- **Iptables** - Advanced firewall
- **AppArmor** - Mandatory access control

#### Desktop Environment
- **Openbox** - Lightweight window manager
- **XFCE4** - Complete desktop session (panels, settings, session manager)
- **Xephyr** - Nested X server (isolated GUI window)
- **Thunar** - File manager with custom actions
- **Mousepad** - Text editor
- **Ristretto/GPicView** - Image viewers
- **Galculator** - Calculator
- **Onboard** - Virtual keyboard
- **NetworkManager** - WiFi/network management (auto-starts)

### Custom Features
- **Panic Button** - Instant data wipe and container destruction
- **Shared Exchange Directory** - Secure file transfer between host and container
- **Custom Thunar Actions** - Right-click encryption/decryption in file manager
- **Persistent GnuPG Keyring** - Keys survive container restarts
- **AmneziaWG Auto-Connect** - VPN starts automatically when network available

---

## Quick Start

### Prerequisites

**Linux:**
```bash
# Install Docker
sudo pacman -S docker          # Arch Linux
sudo apt install docker.io     # Debian/Ubuntu

# Install Xephyr (for GUI)
sudo pacman -S xorg-server-xephyr  # Arch Linux
sudo apt install xserver-xephyr    # Debian/Ubuntu

# Enable Docker service
sudo systemctl enable --now docker
sudo usermod -aG docker $USER  # Add user to docker group (logout/login required)
```

**macOS:**
- Install [Docker Desktop for Mac](https://docs.docker.com/desktop/install/mac-install/)
- Install XQuartz for X11 support: `brew install --cask xquartz`

**Windows:**
- Install [Docker Desktop for Windows](https://docs.docker.com/desktop/install/windows-install/)
- Install [VcXsrv](https://sourceforge.net/projects/vcxsrv/) for X11 support

### Installation

```bash
# Clone the repository
git clone https://github.com/YOUR_USERNAME/bqo.git
cd bqo

# Build the image (--no-cache ensures fresh build)
./build.sh

# Launch BQO in GUI mode
./bqo-launcher.sh --gui
```

---

## Usage

### Launch Modes

**GUI Mode (Default):**
```bash
./bqo-launcher.sh --gui
```
- Opens isolated Xephyr window with full desktop
- Desktop appears in movable, resizable window
- Complete isolation from host system

**CLI Mode:**
```bash
./bqo-launcher.sh --cli
```
- Terminal-only access
- Lighter resource usage

**Custom Window Size:**
```bash
./bqo-launcher.sh --gui --size 1920x1080
```

### Data Persistence

All user data persists in `~/.bqo_data/` on the host system:

```
~/.bqo_data/
├── .config/          # Application configurations
├── .local/           # Local application data
├── .cache/           # Application cache
├── .gnupg/           # GnuPG keyring (700 permissions)
├── .bqo_keys/        # Age keys and recipients (700 permissions)
├── .awg/             # AmneziaWG VPN configs (700 permissions)
├── Desktop/          # Desktop files
└── shared_exchange/  # Shared directory with host (777 permissions)
```

**Important:** Data persists until:
1. Manual deletion: `./bqo-launcher.sh --reset`
2. Panic button activation (inside BQO)
3. Manual removal: `rm -rf ~/.bqo_data`

### Panic Button

**Emergency data destruction:**
```bash
# Inside BQO container:
bqo-panic
```

This will:
- Securely wipe all data in `~/.bqo_data/`
- Shred encryption keys
- Destroy GnuPG keyring
- Remove all persistent volumes
- Exit container immediately

### Shared Directory

Transfer files between host and container:

**Host → Container:**
```bash
# On host:
cp secret.txt ~/.bqo_data/shared_exchange/

# Inside BQO:
# Files appear in ~/shared_exchange/ and Desktop/shared_exchange symlink
```

**Container → Host:**
```bash
# Inside BQO:
cp encrypted.age ~/shared_exchange/

# On host:
ls ~/.bqo_data/shared_exchange/
```

---

## Network Configuration

### AmneziaWG (Stealth VPN)

Place your AmneziaWG config in `~/.bqo_data/.awg/`:
```bash
# On host:
cp my-vpn.conf ~/.bqo_data/.awg/wg0.conf

# Inside BQO:
sudo awg-quick up wg0
```

Auto-connect on network change is enabled via NetworkManager dispatcher.

### Tor

Tor starts automatically. Use with:
```bash
# Route command through Tor
torsocks curl https://check.torproject.org

# Or use proxychains
proxychains4 firefox
```

### DNSCrypt

DNSCrypt runs on port 5353 with iptables redirecting port 53:
```bash
# Verify DNSCrypt is running
ss -lnp | grep 5353

# Test encrypted DNS
dig @127.0.0.1 example.com
```

---

## Cryptography Quick Reference

### File Encryption with Age

```bash
# Encrypt file
age -r age1xxxxxxxxxx -o secret.txt.age secret.txt

# Decrypt file
age -d -i ~/.bqo_keys/key.txt secret.txt.age > secret.txt

# Generate new keypair
age-keygen -o ~/.bqo_keys/mykey.txt
```

### GnuPG Encryption

```bash
# Generate keypair
gpg --full-generate-key

# Encrypt file
gpg -e -r user@example.com document.pdf

# Decrypt file
gpg -d document.pdf.gpg > document.pdf

# Sign file
gpg --detach-sign document.pdf
```

### Tomb Encrypted Containers

```bash
# Create encrypted tomb (100MB)
tomb dig -s 100 secret.tomb
tomb forge secret.tomb.key
tomb lock secret.tomb -k secret.tomb.key

# Open tomb
tomb open secret.tomb -k secret.tomb.key

# Close tomb
tomb close secret
```

### Secure File Deletion

```bash
# Shred single file (35-pass DoD standard)
shred -vfz -n 35 sensitive.txt

# Secure delete with srm
srm -vz sensitive.txt

# Wipe free space
sfill -v /path/to/mount
```

---

## Thunar Custom Actions

Right-click any file in Thunar to access:
- **Encrypt with Age** - Quick file encryption
- **Decrypt with Age** - Quick file decryption
- **Remove Metadata** - Strip EXIF/metadata with MAT2
- **Secure Delete** - Military-grade file shredding
- **Calculate Hash** - SHA256/SHA512 checksums

---

## Platform-Specific Notes

### Linux
- Native Docker support
- Best performance
- Full hardware access (WiFi, USB, etc.)
- NetworkManager auto-starts for WiFi

### macOS
- Requires XQuartz for X11
- USB/WiFi passthrough limited by Docker Desktop
- Performance overhead from hypervisor

### Windows
- Requires VcXsrv or similar X server
- WSL2 backend recommended
- Limited hardware passthrough

---

## Troubleshooting

### Xephyr window is black
```bash
# Inside BQO terminal:
feh --bg-fill ~/.config/wallpaper.png
```

### NetworkManager not starting
```bash
# Inside BQO:
sudo NetworkManager &
```

### Can't connect to WiFi
Ensure host system has WiFi access and BQO is using `--network=host`.

### Panic button not working
```bash
# Manual emergency wipe:
rm -rf ~/.bqo_data
docker rm -f bqo
```

---

## Building from Source

```bash
# Clean build (no cache)
./build.sh

# Manual build
docker build --network=host --no-cache -t bqo:debian12 -f Dockerfile.debian12 .
```

---

## Project Structure

```
bqo/
├── Dockerfile.debian12          # Main Dockerfile (Debian 12 Bookworm)
├── bqo-launcher.sh              # Main launcher script
├── build.sh                     # Build script (--no-cache)
├── config/
│   ├── wallpaper.png            # Desktop background
│   ├── applications/            # Custom .desktop files
│   ├── conky/                   # System monitor config
│   ├── gtk-3.0/                 # GTK theme
│   ├── xfce4/                   # XFCE4 configurations
│   └── amneziawg/               # AmneziaWG example configs
└── scripts/
    ├── desktop/
    │   └── startx-bqo.sh        # Desktop startup script
    ├── network/
    │   ├── bqo-tor.sh           # Tor activation
    │   ├── bqo-awg.sh           # AmneziaWG management
    │   ├── bqo-clearnet.sh      # Direct internet
    │   └── bqo-status.sh        # Network status
    └── system/
        ├── bqo-panic.sh         # Emergency wipe
        └── bqo-firewall.sh      # Firewall management
```

---

## License

This project is released under the **MIT License**.

---

## Contributing

Contributions are welcome! Please:
1. Fork the repository
2. Create a feature branch
3. Submit a pull request

**Security issues:** Report privately via GitHub Security Advisory.

---

## Credits

- **AmneziaVPN** - Stealth VPN protocol
- **Tor Project** - Anonymous networking
- **Age** - Modern encryption by @FiloSottile
- **Tomb** - Encrypted storage by @jaromil
- **Debian Project** - Stable base system
- **XFCE** - Lightweight desktop environment

---

## Disclaimer

This tool is for **educational and legitimate privacy purposes only**. Users are responsible for compliance with local laws. The authors assume no liability for misuse.

---

**Built with privacy. Designed to forget.**
