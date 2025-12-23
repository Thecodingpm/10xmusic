# 🎵 Personal Music App

A beautiful iOS music app with Spotify-like UI that lets you search, stream, and download music for offline playback.

![Flutter](https://img.shields.io/badge/Flutter-3.0+-blue.svg)
![iOS](https://img.shields.io/badge/iOS-11.0+-black.svg)

## ✨ Features

- 🔍 **Search Music** - Powered by Spotify API
- 🎵 **Stream Instantly** - High-quality audio from YouTube
- 📥 **Offline Downloads** - Save music locally on your device
- 🎨 **Beautiful UI** - Dark theme inspired by Spotify
- 🎧 **Background Playback** - Music continues when app is minimized
- 💾 **Persistent Storage** - Your downloads survive app reinstalls
- 🔀 **Queue Management** - Shuffle, repeat, and build playlists

## 📸 Screenshots

> Beautiful Spotify-inspired dark theme with smooth animations

## 🚀 Getting Started

See [SETUP_GUIDE.md](SETUP_GUIDE.md) for detailed setup instructions.

### Quick Start

1. **Get Spotify API credentials** (free, 5 minutes)
   - Visit https://developer.spotify.com/dashboard
   - Create an app and copy your Client ID and Client Secret

2. **Add credentials**
   - Open `lib/services/spotify_service.dart`
   - Replace `YOUR_CLIENT_ID` and `YOUR_CLIENT_SECRET`

3. **Install on iPhone**
   ```bash
   flutter run
   ```

## 🏗️ Architecture

### Tech Stack
- **Flutter** - Cross-platform UI framework
- **Spotify API** - Music metadata and search
- **YouTube** - High-quality audio streaming
- **SQLite** - Local database
- **just_audio** - Audio playback
- **Provider** - State management

### Services
- `spotify_service.dart` - Spotify API integration
- `youtube_service.dart` - YouTube audio extraction
- `download_service.dart` - Download queue & file management
- `audio_player_service.dart` - Audio playback controls
- `database_service.dart` - SQLite database operations

## 📱 iOS Provisioning

This app uses Xcode's 7-day free provisioning:
- ✅ Your downloads persist even after the certificate expires
- ✅ Simply rebuild and reinstall after 7 days
- ✅ All your data remains intact

## 🔒 Privacy

- No data collection
- No analytics
- No user accounts required
- All data stored locally on your device

## ⚠️ Legal Notice

This app is intended for **personal use only**. Please respect copyright laws and artist rights. Only download music you have the right to access.

## 📄 License

This project is for personal use. 

---

Built with ❤️ using Flutter
