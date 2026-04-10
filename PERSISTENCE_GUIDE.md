# BQO Persistence Guide

**Ephemeral vs Persistent containers - Choose your workflow**

---

## 🔄 Two Modes Available

### 1. Ephemeral Mode (Default)

**Script:** `run-bqo.sh`

**Behavior:**
- Container is **deleted** on exit (`--rm` flag)
- Only `shared_exchange/` and `.bqo_keys/` persist
- All other data (Documents, configs, PGP keys) is **lost**

**Best for:**
- ✅ Testing and experimentation
- ✅ One-time tasks (encrypt file, send message)
- ✅ Maximum privacy (no trace left)
- ✅ Clean slate every session

---

### 2. Persistent Mode (Recommended for daily use)

**Script:** `run-bqo-persistent.sh`

**Behavior:**
- Container is **saved** on exit (no `--rm` flag)
- **All data** persists between sessions
- Resume exactly where you left off

**Best for:**
- ✅ Daily driver workflow
- ✅ Long-term projects
- ✅ Persistent PGP keyring
- ✅ Saved browser bookmarks/history
- ✅ Installed Ch1ffr3punk tools

---

## 📂 What Persists in Each Mode

### Ephemeral Mode (`run-bqo.sh`)

| Directory | Persists? | Host Location | Notes |
|-----------|-----------|---------------|-------|
| `/home/bqo/shared_exchange/` | ✅ Yes | `~/.bqo_data/` | Shared files only |
| `/home/bqo/.bqo_keys/` | ✅ Yes | `~/.bqo_keys/` | PGP recipients keys |
| `/home/bqo/Documents/` | ❌ No | (deleted) | Lost on exit |
| `/home/bqo/.config/` | ❌ No | (deleted) | Reset to defaults |
| `/home/bqo/.gnupg/` | ❌ No | (deleted) | **PGP keys lost!** |
| `/home/bqo/.cache/` | ❌ No | (deleted) | Browser cache lost |
| `/home/bqo/.local/` | ❌ No | (deleted) | Apps data lost |
| Container itself | ❌ No | (deleted) | Recreated each time |

---

### Persistent Mode (`run-bqo-persistent.sh`)

| Directory | Persists? | Host Location | Notes |
|-----------|-----------|---------------|-------|
| `/home/bqo/shared_exchange/` | ✅ Yes | `~/.bqo_data/` | Shared files |
| `/home/bqo/.bqo_keys/` | ✅ Yes | `~/.bqo_keys/` | PGP recipients |
| `/home/bqo/Documents/` | ✅ Yes | `~/.bqo_persistent/home/` | User documents |
| `/home/bqo/.config/` | ✅ Yes | `~/.bqo_persistent/config/` | App configs |
| `/home/bqo/.gnupg/` | ✅ Yes | `~/.bqo_persistent/gnupg/` | **PGP keys saved!** |
| `/home/bqo/.cache/` | ✅ Yes | `~/.bqo_persistent/cache/` | Browser cache |
| `/home/bqo/.local/` | ✅ Yes | `~/.bqo_persistent/local/` | Apps data |
| Container itself | ✅ Yes | Docker storage | Can resume |

---

## 🚀 Using Persistent Mode

### First Launch

```bash
cd /home/gabriel1/bqo
./run-bqo-persistent.sh
```

**What happens:**
1. Creates `~/.bqo_persistent/` directory structure
2. Creates named container: `bqo-workstation`
3. Mounts all persistent volumes
4. Launches interactive shell

**Inside container, do your work:**
```bash
# Generate PGP key (will persist!)
gpg --full-generate-key

# Create documents
mkdir -p ~/Documents/projects
echo "My notes" > ~/Documents/projects/notes.txt

# Configure Gajim XMPP client
gajim  # Settings will be saved

# Compile Ch1ffr3punk tools
cd /opt/ch1ffr3punk
./build.sh  # Binaries will persist
```

**Exit container:**
```bash
exit  # Or Ctrl+D
```

**Container stops but is NOT deleted.**

---

### Resume Session

```bash
./run-bqo-persistent.sh
```

**What happens:**
1. Script detects existing container
2. Restarts the same container
3. All your data is still there!

**Verify persistence:**
```bash
# PGP keys still there
gpg --list-keys

# Documents still there
cat ~/Documents/projects/notes.txt

# Ch1ffr3punk binaries still there
ls ~/.local/bin/
```

---

## 🗂️ Persistent Directory Structure

### Host Side

```
~/.bqo_persistent/
├── home/             # Maps to /home/bqo/Documents/
│   ├── projects/
│   ├── downloads/
│   └── ...
├── config/           # Maps to /home/bqo/.config/
│   ├── openbox/
│   ├── Thunar/
│   ├── gajim/
│   └── ...
├── gnupg/            # Maps to /home/bqo/.gnupg/
│   ├── pubring.kbx   # PGP public keys
│   ├── private-keys-v1.d/  # PGP private keys
│   └── trustdb.gpg
├── cache/            # Maps to /home/bqo/.cache/
│   ├── chromium/
│   └── ...
└── local/            # Maps to /home/bqo/.local/
    ├── bin/          # Compiled Ch1ffr3punk tools
    └── share/
```

---

## 🔐 Security Considerations

### Persistent Mode Risks

⚠️ **Persistent data is stored UNENCRYPTED on host**

**What's at risk:**
- PGP private keys in `~/.bqo_persistent/gnupg/`
- Browser history in `~/.bqo_persistent/cache/`
- Saved passwords in `~/.bqo_persistent/config/`
- Documents in `~/.bqo_persistent/home/`

**Mitigation:**

1. **Encrypt the persistent directory:**
```bash
# Stop container first
docker stop bqo-workstation

# Create encrypted Tomb container
tomb dig -s 5000 ~/.bqo_persistent.tomb  # 5GB
tomb forge ~/.bqo_persistent.tomb.key
tomb lock ~/.bqo_persistent.tomb -k ~/.bqo_persistent.tomb.key

# Open tomb
tomb open ~/.bqo_persistent.tomb -k ~/.bqo_persistent.tomb.key

# Move data inside tomb
mv ~/.bqo_persistent /media/bqo_persistent.tomb/data
ln -s /media/bqo_persistent.tomb/data ~/.bqo_persistent

# Now persistent data is encrypted!
```

2. **Use LUKS encrypted partition:**
```bash
# Create encrypted partition for ~/.bqo_persistent/
# Mount on boot with crypttab
```

3. **Use ephemeral mode** for sensitive sessions

---

### Ephemeral Mode Security

✅ **No persistent data** (except shared_exchange and keys)

**Benefits:**
- No trace of browsing history
- No cached credentials
- No temporary files
- Clean slate every session

**Use ephemeral for:**
- Whistleblowing
- Sensitive communications
- Temporary access to untrusted networks
- One-time operations

---

## 🛠️ Management Commands

### Stop Persistent Container

```bash
docker stop bqo-workstation
```

### Resume Persistent Container

```bash
docker start -ai bqo-workstation

# Or use the script
./run-bqo-persistent.sh
```

### Delete Container (Keep Data)

```bash
# Delete container
docker rm bqo-workstation

# Data still exists in ~/.bqo_persistent/
# Next run of script will create new container with same data
```

### Delete Everything (WARNING!)

```bash
# Stop and delete container
docker stop bqo-workstation 2>/dev/null || true
docker rm bqo-workstation 2>/dev/null || true

# Delete ALL persistent data (IRREVERSIBLE!)
rm -rf ~/.bqo_persistent

# Also delete shared data
rm -rf ~/.bqo_data ~/.bqo_keys
```

---

## 🔄 Switching Between Modes

### Ephemeral → Persistent

**Problem:** You started with ephemeral mode, now want persistence

**Solution:**

1. **Before exiting ephemeral container:**
```bash
# Inside ephemeral container
# Copy important data to shared_exchange
cp -r ~/Documents ~/shared_exchange/backup-documents
gpg --export-secret-keys -a > ~/shared_exchange/pgp-keys-backup.asc
```

2. **Exit ephemeral container**

3. **Start persistent container:**
```bash
./run-bqo-persistent.sh
```

4. **Inside persistent container:**
```bash
# Restore data
cp -r ~/shared_exchange/backup-documents ~/Documents/
gpg --import ~/shared_exchange/pgp-keys-backup.asc
shred -vfz ~/shared_exchange/pgp-keys-backup.asc  # Delete backup
```

---

### Persistent → Ephemeral

**Problem:** You want a clean session without affecting persistent data

**Solution:**

Just use the ephemeral script:
```bash
./run-bqo.sh  # Ephemeral mode
```

Both containers can coexist:
- Persistent: `bqo-workstation` (stopped)
- Ephemeral: temporary container (deleted on exit)

---

## 📊 Disk Usage

### Check Persistent Data Size

```bash
# Total size
du -sh ~/.bqo_persistent

# Breakdown by directory
du -sh ~/.bqo_persistent/*
```

**Expected sizes:**
- Fresh install: ~100MB
- After 1 week use: ~500MB - 2GB
- Heavy usage (lots of browser cache): 5-10GB

### Clean Up Cache

```bash
# Stop container first
docker stop bqo-workstation

# Delete cache (browser, thumbnails)
rm -rf ~/.bqo_persistent/cache/*

# Restart container
./run-bqo-persistent.sh
```

---

## 🧪 Testing Persistence

### Test 1: PGP Key Persistence

```bash
# Session 1
./run-bqo-persistent.sh

# Inside container
gpg --full-generate-key  # Create key
gpg --list-keys  # Note key ID
exit

# Session 2
./run-bqo-persistent.sh

# Inside container
gpg --list-keys  # Key should still be there!
```

---

### Test 2: Document Persistence

```bash
# Session 1
./run-bqo-persistent.sh

# Inside container
echo "Test document" > ~/Documents/test.txt
exit

# Session 2
./run-bqo-persistent.sh

# Inside container
cat ~/Documents/test.txt
# Should output: Test document
```

---

### Test 3: Compiled Tools Persistence

```bash
# Session 1
./run-bqo-persistent.sh

# Inside container
cd /opt/ch1ffr3punk
/home/bqo/bin/ch1ffr3punk-build.sh  # Compile tools
ls ~/.local/bin/  # Compiled binaries
exit

# Session 2
./run-bqo-persistent.sh

# Inside container
ls ~/.local/bin/  # Binaries still there!
ocmix-client --help  # Works without recompiling
```

---

## 📖 Summary

### Ephemeral Mode (`run-bqo.sh`)

**Pros:**
- ✅ Maximum privacy (no trace)
- ✅ Clean slate every session
- ✅ No disk space used

**Cons:**
- ❌ Must re-import PGP keys every time
- ❌ Lose browser bookmarks/history
- ❌ Must recompile Ch1ffr3punk tools

**Use for:** One-time tasks, testing, maximum privacy

---

### Persistent Mode (`run-bqo-persistent.sh`)

**Pros:**
- ✅ All data persists
- ✅ Resume where you left off
- ✅ PGP keys saved
- ✅ Compiled tools persist
- ✅ Browser history/bookmarks saved

**Cons:**
- ❌ Persistent data on disk (security risk if unencrypted)
- ❌ Uses disk space (~2-10GB)

**Use for:** Daily driver, long-term projects, development

---

## 🎯 Recommendation

**For most users:**
```bash
# Use persistent mode as default
./run-bqo-persistent.sh

# Encrypt ~/.bqo_persistent/ with Tomb for security
tomb open ~/.bqo_persistent.tomb -k ~/.bqo_persistent.tomb.key
```

**For high-security sessions:**
```bash
# Use ephemeral mode
./run-bqo.sh
```

---

**Author:** BQO Project
**Date:** 9 April 2026
**Version:** BQO 2.0 (Debian 12 Bookworm + Openbox)
