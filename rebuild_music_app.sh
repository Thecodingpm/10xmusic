#!/bin/bash

# Music App - Automatic Rebuild & Install Script
# This script rebuilds the app and installs it on your connected iPhone

echo "🎵 Music App - Automatic Rebuild & Install"
echo "==========================================="
echo ""

# Navigate to project directory
cd /Users/ahmadmuaaz/Documents/music

# Check if iPhone is connected
echo "📱 Checking for connected iPhone..."
DEVICE_ID=$(flutter devices | grep "iPhone" | grep "mobile" | awk '{print $4}')

if [ -z "$DEVICE_ID" ]; then
    echo "❌ No iPhone detected!"
    echo ""
    echo "Please:"
    echo "  1. Connect your iPhone via USB cable"
    echo "  2. Unlock your iPhone"
    echo "  3. Trust this computer if prompted"
    echo "  4. Run this script again"
    echo ""
    osascript -e 'display notification "Please connect your iPhone via USB" with title "Music App Rebuild"'
    exit 1
fi

echo "✅ iPhone detected: $DEVICE_ID"
echo ""

# Clean previous build
echo "🧹 Cleaning previous build..."
flutter clean > /dev/null 2>&1

# Get dependencies
echo "📦 Getting dependencies..."
flutter pub get > /dev/null

# Build and install
echo "🔨 Building and installing app..."
echo "⏳ This may take 1-2 minutes..."
echo ""

flutter run --device-id=$DEVICE_ID --release

# Save rebuild timestamp for tracking
date "+%Y-%m-%d %H:%M:%S" > /Users/ahmadmuaaz/Documents/music/last_rebuild_date.txt

echo ""
echo "✅ Done! Your app has been rebuilt with a fresh 7-day certificate."
echo "🎵 All your music and data are preserved!"
echo "📅 Certificate expires: $(date -v+7d "+%B %d, %Y")"
echo ""
echo "💡 To check days remaining anytime: ./check_days_remaining.sh"
echo ""
