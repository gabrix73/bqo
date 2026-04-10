# BQO Persistence - Quick Reference

**Choose your workflow in 10 seconds**

---

## 🔄 Two Modes

### Ephemeral (Clean Slate)

```bash
./run-bqo.sh
```

**What persists:**
- ✅ `~/shared_exchange/` only
- ✅ `~/.bqo_keys/` only
- ❌ Everything else deleted on exit

**Use for:** Privacy, testing, one-time tasks

---

### Persistent (Resume Sessions)

```bash
./run-bqo-persistent.sh
```

**What persists:**
- ✅ ALL files and configurations
- ✅ PGP keys
- ✅ Browser history/bookmarks
- ✅ Compiled tools
- ✅ Documents

**Use for:** Daily driver, long-term projects

---

## 📂 Persistent Data Location

**Host:** `~/.bqo_persistent/`

```
~/.bqo_persistent/
├── home/      → /home/bqo/Documents/
├── config/    → /home/bqo/.config/
├── gnupg/     → /home/bqo/.gnupg/ (PGP keys!)
├── cache/     → /home/bqo/.cache/
└── local/     → /home/bqo/.local/
```

---

## 🛠️ Common Commands

### Start persistent container
```bash
./run-bqo-persistent.sh
```

### Resume existing session
```bash
./run-bqo-persistent.sh  # Same command!
```

### Stop container
```bash
docker stop bqo-workstation
```

### Delete container (keep data)
```bash
docker rm bqo-workstation
```

### Delete ALL data (WARNING!)
```bash
rm -rf ~/.bqo_persistent ~/.bqo_data ~/.bqo_keys
```

---

## 🔐 Security Warning

⚠️ **Persistent data is UNENCRYPTED**

**Recommended:** Encrypt with Tomb
```bash
tomb open ~/.bqo_persistent.tomb -k ~/.bqo_persistent.tomb.key
```

See **PERSISTENCE_GUIDE.md** for full encryption guide.

---

## 🎯 Quick Decision

**Need persistent PGP keys?** → Use `run-bqo-persistent.sh`

**Maximum privacy/clean slate?** → Use `run-bqo.sh`

**Both can coexist!**

---

**Full guide:** PERSISTENCE_GUIDE.md
