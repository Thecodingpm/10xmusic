# 🎵 How to Check Days Remaining

## 📱 In the App (Best Way)

When you open the Music app on your iPhone, you'll see a **banner at the top**:

- **🟢 GREEN banner** = 3-7 days remaining (You're good!)
- **🟡 ORANGE banner** = 2 days remaining (Rebuild soon)
- **🔴 RED banner** = 0-1 days remaining (Rebuild NOW!)

The banner shows:
- Exact number of days remaining
- "Reset" button to restart the timer
- "X" button to hide the banner temporarily

---

## 💻 From Your Mac (Quick Check)

Run this command anytime:

```bash
cd /Users/ahmadmuaaz/Documents/music
./check_days_remaining.sh
```

This will show:
- 🟢/🟡/🔴 Days remaining
- Last rebuild date
- When to rebuild next

---

## 📊 Example Output

```
🎵 Music App Certificate Status
================================

🟢 Days Remaining: 5 days
📅 Last Rebuilt: 2025-12-20 14:23:53

✅ App is working fine
   Next rebuild in ~5 days
```

---

## 🔄 When to Rebuild

### **Manual Check:**
1. Open Music app on iPhone
2. Look at the banner color:
   - Green = Relax, you have time
   - Orange = Rebuild soon (in 1-2 days)
   - Red = Rebuild NOW!

### **Or from Mac:**
```bash
./check_days_remaining.sh
```

### **Automatic:**
Your Mac will try to rebuild automatically every 6 days at 10 AM (if iPhone is connected)

---

## 🎯 Quick Commands

Check days remaining:
```bash
./check_days_remaining.sh
```

Rebuild now:
```bash
./rebuild_music_app.sh
```

That's it! 🎉
