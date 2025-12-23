# 🎵 Music App - Auto-Rebuild Guide

Your Music app now has an **automatic rebuild system**! Here's everything you need to know:

---

## 🚀 Quick Setup (ONE TIME ONLY)

Run this command **once** to activate auto-rebuild:

```bash
cd /Users/ahmadmuaaz/Documents/music
./setup_auto_rebuild.sh
```

**That's it!** The system is now active.

---

## 📅 How It Works

### **Automatic Mode** (After setup)
- Every **6 days at 10:00 AM**, your Mac will:
  1. Check if your iPhone is connected via USB
  2. If connected → Automatically rebuild and install the app
  3. If NOT connected → Send you a notification to connect it

### **Manual Mode** (Anytime you want)
Just run this **one simple command**:

```bash
cd /Users/ahmadmuaaz/Documents/music
./rebuild_music_app.sh
```

**Requirements:**
- iPhone connected via USB
- iPhone unlocked
- Computer trusted on iPhone

---

## ✅ Benefits

1. **Never lose your data** - All songs, playlists, and downloads are preserved
2. **One-click rebuild** - No need to navigate Xcode or remember commands
3. **Automatic reminders** - Mac reminds you when it's time to rebuild
4. **Fresh 7-day certificate** - App works for another week

---

## 🎯 What To Do Now

### **Option 1: Install Auto-Rebuild** (Recommended)
```bash
cd /Users/ahmadmuaaz/Documents/music
./setup_auto_rebuild.sh
```

### **Option 2: Just Manual Rebuild**
- Don't install anything
- When your app expires, just run:
  ```bash
  cd /Users/ahmadmuaaz/Documents/music
  ./rebuild_music_app.sh
  ```

---

## 🔧 Advanced Options

### **Check if auto-rebuild is active:**
```bash
launchctl list | grep musicapp
```

### **Disable auto-rebuild:**
```bash
launchctl unload ~/Library/LaunchAgents/com.musicapp.autorebuild.plist
```

### **Re-enable auto-rebuild:**
```bash
launchctl load ~/Library/LaunchAgents/com.musicapp.autorebuild.plist
```

### **View rebuild logs:**
```bash
cat /Users/ahmadmuaaz/Documents/music/rebuild_log.txt
```

---

## 📱 Important Notes

- **Always connect via USB**: Wireless debugging doesn't work for automatic rebuilds
- **Keep Mac on**: Auto-rebuild only works when Mac is powered on
- **Trust your Mac**: First time requires you to "Trust This Computer" on iPhone
- **Your Data is Safe**: Database and downloads survive ALL rebuilds

---

## ❓ Common Questions

**Q: Will I lose my music when rebuilding?**  
A: **NO!** All your downloads, playlists, and favorites are preserved.

**Q: Do I need to be home for auto-rebuild?**  
A: Your Mac needs to be on and iPhone connected at 10 AM on rebuild day.

**Q: Can I change the rebuild time?**  
A: Yes! Edit `com.musicapp.autorebuild.plist` and change the `Hour` value.

**Q: What if I miss the auto-rebuild?**  
A: Just run the manual script anytime: `./rebuild_music_app.sh`

---

## 🎉 You're All Set!

Now you have:
- ✅ One-click manual rebuild script
- ✅ Optional automatic rebuild every 6 days
- ✅ Notifications when iPhone needs to be connected
- ✅ All your data is always preserved

**First rebuild right now?**
```bash
cd /Users/ahmadmuaaz/Documents/music
./rebuild_music_app.sh
```
