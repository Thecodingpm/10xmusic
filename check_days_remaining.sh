#!/bin/bash

# Check how many days remaining on Music App certificate

PREFS_FILE="$HOME/Library/Preferences/com.personal.musicapp.music.plist"

# Check if app has been installed (preferences exist)
if [ ! -f "$PREFS_FILE" ]; then
    echo "⚠️  Music app has not been installed yet or preferences not found"
    echo ""
    echo "After installing the app, this script will show days remaining."
    exit 1
fi

# Try to read install date from shared preferences
# Note: This is stored in iOS app's SharedPreferences, not accessible from Mac
# So we'll calculate based on the rebuild log or use a local tracker

LOG_FILE="/Users/ahmadmuaaz/Documents/music/last_rebuild_date.txt"

if [ -f "$LOG_FILE" ]; then
    INSTALL_DATE=$(cat "$LOG_FILE")
    INSTALL_TIMESTAMP=$(date -j -f "%Y-%m-%d %H:%M:%S" "$INSTALL_DATE" +%s 2>/dev/null)
    
    if [ -z "$INSTALL_TIMESTAMP" ]; then
        echo "⚠️  Could not read last rebuild date"
        echo ""
        echo "📱 Open the Music app on your iPhone to see days remaining in the app"
        exit 1
    fi
    
    NOW_TIMESTAMP=$(date +%s)
    DIFF_SECONDS=$((NOW_TIMESTAMP - INSTALL_TIMESTAMP))
    DAYS_ELAPSED=$((DIFF_SECONDS / 86400))
    DAYS_REMAINING=$((7 - DAYS_ELAPSED))
    
    if [ $DAYS_REMAINING -lt 0 ]; then
        DAYS_REMAINING=0
    fi
    
    # Color output based on days remaining
    if [ $DAYS_REMAINING -le 1 ]; then
        COLOR="\033[1;31m"  # Red
        ICON="🔴"
    elif [ $DAYS_REMAINING -eq 2 ]; then
        COLOR="\033[1;33m"  # Yellow/Orange
        ICON="🟡"
    else
        COLOR="\033[1;32m"  # Green
        ICON="🟢"
    fi
    RESET="\033[0m"
    
    echo ""
    echo "🎵 Music App Certificate Status"
    echo "================================"
    echo ""
    echo -e "${COLOR}${ICON} Days Remaining: $DAYS_REMAINING days${RESET}"
    echo "📅 Last Rebuilt: $INSTALL_DATE"
    echo ""
    
    if [ $DAYS_REMAINING -le 1 ]; then
        echo "❗ URGENT: Rebuild needed NOW!"
        echo "   Run: ./rebuild_music_app.sh"
    elif [ $DAYS_REMAINING -eq 2 ]; then
        echo "⚠️  Rebuild recommended soon"
        echo "   Run: ./rebuild_music_app.sh"
    else
        echo "✅ App is working fine"
        echo "   Next rebuild in ~$DAYS_REMAINING days"
    fi
    echo ""
    
else
    echo "⚠️  No rebuild history found"
    echo ""
    echo "After rebuilding the app, this script will track days remaining."
    echo ""
    echo "📱 For now, check the green/orange/red banner at the top of the Music app"
fi
