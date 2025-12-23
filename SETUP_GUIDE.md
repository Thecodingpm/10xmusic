# Music App - Setup Guide

## 🎵 Your Personal iOS Music App

This is a Spotify-like music app built with Flutter that lets you:
- Search and browse music via Spotify API
- Stream any track from YouTube  
- Download music for offline playback
- Persistent storage (survives app reinstalls)
- Background audio playback

---

## 📋 Prerequisites

- macOS with Xcode installed
- Apple ID (for 7-day free provisioning)
- Spotify Developer account (free)

---

## 🚀 Quick Start

### 1. Get Spotify API Credentials (5 minutes)

1. Go to https://developer.spotify.com/dashboard
2. Log in or create a free account
3. Click **"Create app"**
4. Fill in:
   - App name: "My Music App" (or anything)
   - App description: "Personal music app"
   - Redirect URI: `http://localhost:8888/callback`
5. Click **"Save"**
6. You'll see your **Client ID** and **Client Secret**

### 2. Add Credentials to the App

Open `lib/services/spotify_service.dart` and replace:

```dart
static const String _clientId = 'YOUR_CLIENT_ID';
static const String _clientSecret = 'YOUR_CLIENT_SECRET';
```

With your actual credentials:

```dart
static const String _clientId = 'abc123...';  // Your Client ID
static const String _clientSecret = 'xyz789...';  // Your Client Secret
```

### 3. Install on Your iPhone

#### Option A: Using Xcode (Recommended)

1. Connect your iPhone to your Mac
2. Open Terminal and navigate to the project:
   ```bash
   cd /Users/ahmadmuaaz/Documents/music
   ```

3. Open the project in Xcode:
   ```bash
   open ios/Runner.xcworkspace
   ```

4. In Xcode:
   - Click on "Runner" in the left sidebar
   - Go to "Signing & Capabilities"
   - Select your Apple ID under "Team"
   - Xcode will automatically provision the app
   
5. Select your iPhone from the device dropdown at the top

6. Click the ▶️ Run button

7. On your iPhone:
   - Go to Settings → General → VPN & Device Management
   - Trust your developer certificate

#### Option B: Using Flutter Command

```bash
cd /Users/ahmadmuaaz/Documents/music
flutter run
```

Then select your device when prompted.

---

## 📱 Using the App

### Home Tab
- View recently played tracks
- Browse featured Spotify playlists
- Quick access to downloads and favorites

### Search Tab
- Search for any song, artist, or album
- Tap a track to stream it instantly
- Tap the download icon to save it offline

### Library Tab
- View all your downloaded music
- Sort by date, title, or artist
- Works completely offline

### Player
- Tap the mini player at the bottom to open full player
- Large album art with blur effect
- Playback controls (play/pause, skip, shuffle, repeat)
- Progress bar

---

## 💡 Important Notes

### About 7-Day Provisioning

Your app certificate expires after 7 days, but:
- ✅ Your downloaded music stays on your iPhone
- ✅ All app data persists
- ✅ You just need to rebuild and reinstall the app

To reinstall after 7 days:
```bash
cd /Users/ahmadmuaaz/Documents/music
flutter run
```

Or use the Xcode Run button again. All your data will still be there!

### Storage Location

Downloaded music is stored at:
```
/var/mobile/Containers/Data/Application/[APP_ID]/Documents/downloads/
```

This persists even when you rebuild the app.

---

## 🎨 Features

✅ **Spotify Integration**: Search millions of songs  
✅ **YouTube Streaming**: High-quality audio streams  
✅ **Offline Downloads**: Save music locally  
✅ **Background Playback**: Music continues when app is minimized  
✅ **Dark Theme**: Beautiful Spotify-inspired UI  
✅ **Queue Management**: Build your perfect playlist  
✅ **Recently Played**: Track your listening history  
✅ **Persistent Storage**: Survives reinstalls  

---

## 🐛 Troubleshooting

### App won't install
- Make sure you've trusted your developer certificate in iPhone Settings
- Try cleaning the build: `flutter clean && flutter pub get`

### Music won't stream
- Check your internet connection
- Verify Spotify credentials are correct

### Downloads fail
- Check available storage on your iPhone
- Ensure the app has necessary permissions

### After 7 days, app won't open
- This is normal! Just rebuild: `flutter run`
- Your data is safe and will be there when you reinstall

---

## 📝 Project Structure

```
music/
├── lib/
│   ├── models/         # Data models
│   ├── services/       # Business logic
│   │   ├── spotify_service.dart       # Spotify API
│   │   ├── youtube_service.dart       # YouTube audio
│   │   ├── download_service.dart      # Download manager
│   │   ├── audio_player_service.dart  # Audio playback
│   │   └── database_service.dart      # Local database
│   ├── screens/        # UI screens
│   ├── widgets/        # Reusable widgets
│   └── utils/          # Theme & constants
├── ios/                # iOS specific files
└── pubspec.yaml        # Dependencies
```

---

## 🎯 Next Steps

1. ✅ Add your Spotify credentials
2. ✅ Build and install on your iPhone
3. 🎵 Search for your favorite music
4. 📥 Download songs for offline listening
5. 🎧 Enjoy!

---

**Note**: This app is for personal use only. Respect copyright laws and artist rights.
