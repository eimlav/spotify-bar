# SpotifyBar

A lightweight macOS menu bar app that shows your currently playing Spotify track and lets you quickly add songs to your playlists.

![macOS 13+](https://img.shields.io/badge/macOS-13%2B-blue)
![Swift 5.9+](https://img.shields.io/badge/Swift-5.9%2B-orange)

## Features

- **Now Playing** - Displays the current track, artist, and album artwork in the menu bar
- **Quick Add to Playlist** - Add the currently playing song to any of your playlists in two clicks
- **Playlist Search** - Search across all your playlists to find the right one fast
- **Persistent Sessions** - Tokens are stored securely in the macOS Keychain so you stay signed in
- **No Dock Icon** - Runs entirely in the menu bar without cluttering your dock

## Installation

### Pre-built App

1. Download `SpotifyBar.app` from the latest release
2. Move it to `/Applications`
3. Open it — if macOS blocks it, go to **System Settings > Privacy & Security** and click **Open Anyway**

### Build from Source

Requires **Xcode 15+** (or Swift 5.9+ toolchain) and **macOS 13 Ventura** or later.

```bash
git clone https://github.com/eimhinlaverty/spotify-bar.git
cd spotify-bar
./scripts/bundle.sh
```

This builds a release binary, creates the `SpotifyBar.app` bundle, and code-signs it with an ad-hoc signature. The resulting app is placed in the project root.

To run it:

```bash
open SpotifyBar.app
```

## Usage

1. Launch SpotifyBar — a **♫** icon appears in your menu bar
2. Click it and sign in with your Spotify account
3. The menu bar will show the currently playing track (e.g. `♫ Song Name - Artist`)
4. Click the menu bar icon to see artwork and track details, or to add the song to a playlist
5. Use **Settings** to sign out or quit

## Development Guide

### Project Structure

```
Sources/SpotifyBar/
├── SpotifyBarApp.swift          # App entry point (MenuBarExtra scene)
├── Models/
│   ├── Track.swift              # Track data model
│   └── Playlist.swift           # Playlist data model
├── Services/
│   ├── SpotifyAuthService.swift # OAuth 2.0 PKCE authentication
│   ├── SpotifyAPIService.swift  # Spotify Web API client
│   ├── KeychainService.swift    # macOS Keychain wrapper
│   ├── CallbackServer.swift     # Local TCP server for OAuth redirect
│   └── Logger.swift             # File-based logging
├── ViewModels/
│   └── SpotifyBarViewModel.swift # Central state management
└── Views/
    ├── MenuBarView.swift        # Main menu bar popup
    ├── LoginView.swift          # Sign-in screen
    ├── PlaylistListView.swift   # Playlist selector with search
    └── SettingsView.swift       # Settings and sign-out
```

### Architecture

- **MVVM** with SwiftUI — `SpotifyBarViewModel` is the single `@ObservableObject` driving all views
- **Swift Concurrency** — Services use `actor` isolation; the ViewModel is `@MainActor`
- **No external dependencies** — built entirely on Apple frameworks (SwiftUI, Foundation, CryptoKit, Network, Security)

### Building

```bash
# Debug build
swift build

# Release build
swift build -c release

# Build + bundle into .app
./scripts/bundle.sh
```

### Key Configuration

| Item | Value |
|------|-------|
| Bundle ID | `com.eimhinlaverty.SpotifyBar` |
| Spotify Client ID | `04232ec70d9d4ec68af1fae265003095` |
| OAuth Redirect URI | `http://127.0.0.1:8391/callback` |
| OAuth Scopes | `user-read-currently-playing`, `playlist-read-private`, `playlist-modify-private`, `playlist-modify-public` |
| Track Polling Interval | 5 seconds |
| Log File | `~/Library/Logs/SpotifyBar/spotifybar.log` |

### Debugging

Logs are written to `~/Library/Logs/SpotifyBar/spotifybar.log` with timestamps and log levels (`info`, `error`, `debug`). Tail the log while running:

```bash
tail -f ~/Library/Logs/SpotifyBar/spotifybar.log
```

## License

📋 **Apache Licence**: [See here](./LICENCE.txt).
