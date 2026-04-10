# SpotifyBar

macOS menu bar app that shows the currently playing Spotify track and lets users add songs to playlists.

## Tech Stack

- Swift 5.9+, macOS 13+, SwiftUI
- No external dependencies — uses only Apple frameworks
- Swift Package Manager (not Xcode project)

## Build Commands

```bash
swift build                # Debug build
swift build -c release     # Release build
./scripts/bundle.sh        # Build + create SpotifyBar.app bundle
```

## Architecture

- **MVVM**: Single `SpotifyBarViewModel` (@MainActor, ObservableObject) drives all views
- **Services are actors**: `SpotifyAuthService`, `SpotifyAPIService`, `CallbackServer`
- **KeychainService** and **Logger** are enums with static methods (no instantiation)

## Key Details

- OAuth 2.0 with PKCE flow — no client secret needed
- OAuth callback handled by a local TCP server on port **8391** (CallbackServer)
- Tokens stored in macOS Keychain under service `com.eimhinlaverty.SpotifyBar`
- Track polling every 5 seconds via async Task loop
- Token refresh retries up to 3 times before auto sign-out
- Menu bar title truncated to 40 chars with ♫ prefix
- `LSUIElement = true` in Info.plist (no dock icon)
- Bundle ID: `com.eimhinlaverty.SpotifyBar`
- Log file: `~/Library/Logs/SpotifyBar/spotifybar.log`

## File Layout

```
Sources/SpotifyBar/
  SpotifyBarApp.swift           # @main entry, MenuBarExtra scene
  Models/                       # Track, Playlist structs
  Services/                     # Auth, API, Keychain, CallbackServer, Logger
  ViewModels/                   # SpotifyBarViewModel
  Views/                        # MenuBarView, LoginView, PlaylistListView, SettingsView
resources/Info.plist            # App bundle config
scripts/bundle.sh               # Build + bundle + codesign script
```
