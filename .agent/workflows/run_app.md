---
description: Run the Flutter music app
---
# Steps to run the app locally
1. Ensure you have Flutter SDK installed and configured.
2. Open a terminal and navigate to the project root:
   ```
   cd /Users/ahmadmuaaz/Documents/music
   ```
3. Get dependencies:
   ```
   flutter pub get
   ```
4. Run the app on your desired platform (e.g., iOS simulator, Android emulator, macOS):
   ```
   flutter run
   ```
5. The app should launch with the new Spotify‑like UI, including Home, Search, and Library screens, a revamped MiniPlayer, and dummy featured playlists.

# Optional
- To build a release bundle for macOS:
  ```
  flutter build macos
  ```
- To build for iOS:
  ```
  flutter build ios
  ```
