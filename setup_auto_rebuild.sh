#!/bin/bash

# Setup Auto-Rebuild System for Music App

echo "🎵 Music App - Auto-Rebuild Setup"
echo "=================================="
echo ""

PROJECT_DIR="/Users/ahmadmuaaz/Documents/music"
PLIST_FILE="$PROJECT_DIR/com.musicapp.autorebuild.plist"
LAUNCH_AGENTS_DIR="$HOME/Library/LaunchAgents"
INSTALLED_PLIST="$LAUNCH_AGENTS_DIR/com.musicapp.autorebuild.plist"

# Create LaunchAgents directory if it doesn't exist
mkdir -p "$LAUNCH_AGENTS_DIR"

# Copy plist to LaunchAgents
echo "📋 Installing auto-rebuild scheduler..."
cp "$PLIST_FILE" "$INSTALLED_PLIST"

# Load the launch agent
echo "🚀 Activating auto-rebuild..."
launchctl unload "$INSTALLED_PLIST" 2>/dev/null  # Unload if already exists
launchctl load "$INSTALLED_PLIST"

echo ""
echo "✅ Auto-rebuild system installed!"
echo ""
echo "📅 What happens now:"
echo "   • Every 6 days at 10:00 AM, your Mac will try to rebuild the app"
echo "   • If your iPhone is connected, it will automatically install"
echo "   • If not connected, you'll get a notification"
echo ""
echo "📱 To rebuild manually anytime, just run:"
echo "   cd $PROJECT_DIR"
echo "   ./rebuild_music_app.sh"
echo ""
echo "🔴 To disable auto-rebuild:"
echo "   launchctl unload ~/Library/LaunchAgents/com.musicapp.autorebuild.plist"
echo ""
echo "✅ Setup complete!"
