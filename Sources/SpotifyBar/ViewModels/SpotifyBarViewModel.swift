import SwiftUI

@MainActor
class SpotifyBarViewModel: ObservableObject {
    @Published var currentTrack: Track?
    @Published var recentPlaylists: [Playlist] = []
    @Published var allPlaylists: [Playlist] = []
    @Published var searchQuery: String = ""
    @Published var isAuthenticated = false
    @Published var statusMessage: String?
    @Published var showingPlaylists = false
    @Published var showingSettings = false
    @Published var artworkImage: NSImage?

    private let authService = SpotifyAuthService()
    private let apiService = SpotifyAPIService()
    private var pollingTask: Task<Void, Never>?
    private var accessToken: String?
    private var refreshToken: String?
    private var tokenExpiry: Date?
    private var consecutiveRefreshFailures = 0
    private let maxRefreshFailures = 3

    var menuBarTitle: String {
        guard let track = currentTrack else {
            return isAuthenticated ? "♫ Not Playing" : "♫ SpotifyBar"
        }
        let text = "\(track.name) - \(track.artist)"
        if text.count > 40 {
            return "♫ " + text.prefix(38) + "…"
        }
        return "♫ " + text
    }

    var searchResults: [Playlist] {
        guard !searchQuery.isEmpty else { return [] }
        let query = searchQuery.lowercased()
        let source = allPlaylists.isEmpty ? recentPlaylists : allPlaylists
        return source.filter { $0.name.lowercased().contains(query) }
    }

    var displayPlaylists: [Playlist] {
        return Array(recentPlaylists.prefix(5))
    }

    init() {
        Log.info("SpotifyBar starting up")
        loadStoredTokens()
    }

    func authenticate() {
        Log.info("Starting authentication flow")
        Task {
            do {
                let response = try await authService.authenticate()
                Log.info("Authentication successful")
                saveTokens(response)
                isAuthenticated = true
                consecutiveRefreshFailures = 0
                startPolling()
                await loadPlaylists()
            } catch {
                Log.error("Authentication failed: \(error)")
                statusMessage = "Auth failed: \(error.localizedDescription)"
            }
        }
    }

    func signOut() {
        Log.info("Signing out")
        pollingTask?.cancel()
        pollingTask = nil
        KeychainService.deleteAll()
        accessToken = nil
        refreshToken = nil
        tokenExpiry = nil
        currentTrack = nil
        recentPlaylists = []
        allPlaylists = []
        isAuthenticated = false
        statusMessage = nil
        consecutiveRefreshFailures = 0
        artworkImage = nil
        showingSettings = false
    }

    func addToPlaylist(_ playlist: Playlist) {
        guard let track = currentTrack else {
            statusMessage = "No track playing"
            return
        }
        Log.info("Adding track '\(track.name)' to playlist '\(playlist.name)'")
        Task {
            do {
                let token = try await getValidToken()
                try await apiService.addTrackToPlaylist(accessToken: token, playlistId: playlist.id, trackURI: track.uri)
                Log.info("Track added successfully")
                statusMessage = "Added to \(playlist.name)!"
                clearStatusAfterDelay()
            } catch {
                Log.error("Failed to add track: \(error)")
                statusMessage = "Failed to add track"
                clearStatusAfterDelay()
            }
        }
    }

    func loadPlaylists() async {
        Log.info("Loading playlists")
        do {
            let token = try await getValidToken()
            recentPlaylists = try await apiService.getMyPlaylists(accessToken: token, limit: 10)
            Log.info("Loaded \(recentPlaylists.count) recent playlists")
        } catch {
            Log.error("Failed to load recent playlists: \(error)")
            statusMessage = "Failed to load playlists"
        }
        do {
            let token = try await getValidToken()
            allPlaylists = try await apiService.getAllMyPlaylists(accessToken: token)
            Log.info("Loaded \(allPlaylists.count) total playlists")
        } catch {
            Log.error("Failed to load all playlists: \(error)")
        }
    }

    // MARK: - Private

    private func startPolling() {
        pollingTask?.cancel()
        Log.info("Starting polling (5s interval)")
        pollingTask = Task {
            while !Task.isCancelled {
                await fetchCurrentTrack()
                try? await Task.sleep(for: .seconds(5))
            }
        }
    }

    private func fetchCurrentTrack() async {
        do {
            let token = try await getValidToken()
            let track = try await apiService.getCurrentlyPlaying(accessToken: token)
            // Only re-fetch artwork if the track changed
            if track?.id != currentTrack?.id {
                currentTrack = track
                await fetchArtwork(for: track)
            }
            consecutiveRefreshFailures = 0
        } catch TokenError.noRefreshToken {
            Log.error("No refresh token available, stopping polling")
            handleAuthFailure()
        } catch TokenError.refreshFailed {
            Log.error("Token refresh failed repeatedly, signing out")
            handleAuthFailure()
        } catch {
            Log.debug("Polling error (will retry): \(error)")
        }
    }

    private func fetchArtwork(for track: Track?) async {
        guard let urlString = track?.artworkURL, let url = URL(string: urlString) else {
            artworkImage = nil
            return
        }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            artworkImage = NSImage(data: data)
        } catch {
            Log.debug("Failed to fetch artwork: \(error)")
            artworkImage = nil
        }
    }

    private func handleAuthFailure() {
        pollingTask?.cancel()
        pollingTask = nil
        isAuthenticated = false
        accessToken = nil
        tokenExpiry = nil
        statusMessage = "Session expired — please sign in again"
    }

    private func getValidToken() async throws -> String {
        if let token = accessToken, let expiry = tokenExpiry, Date() < expiry {
            return token
        }
        guard let refresh = refreshToken else {
            throw TokenError.noRefreshToken
        }
        if consecutiveRefreshFailures >= maxRefreshFailures {
            throw TokenError.refreshFailed
        }
        Log.info("Access token expired, refreshing...")
        do {
            let response = try await authService.refreshToken(refresh)
            Log.info("Token refreshed successfully")
            saveTokens(response)
            consecutiveRefreshFailures = 0
            return response.accessToken
        } catch {
            consecutiveRefreshFailures += 1
            Log.error("Token refresh failed (attempt \(consecutiveRefreshFailures)/\(maxRefreshFailures)): \(error)")
            throw TokenError.refreshFailed
        }
    }

    private func saveTokens(_ response: TokenResponse) {
        accessToken = response.accessToken
        if let refresh = response.refreshToken {
            refreshToken = refresh
            KeychainService.save(key: "refresh_token", value: refresh)
        }
        let expiry = Date().addingTimeInterval(TimeInterval(response.expiresIn - 60))
        tokenExpiry = expiry
        KeychainService.save(key: "access_token", value: response.accessToken)
        KeychainService.save(key: "token_expiry", value: String(expiry.timeIntervalSince1970))
        Log.debug("Tokens saved, expires at \(expiry)")
    }

    private func loadStoredTokens() {
        Log.info("Loading stored tokens from Keychain")
        let token = KeychainService.load(key: "access_token")
        let refresh = KeychainService.load(key: "refresh_token")
        let expiryStr = KeychainService.load(key: "token_expiry")
        Log.info("Stored tokens — access: \(token != nil), refresh: \(refresh != nil), expiry: \(expiryStr ?? "nil")")

        guard let token, let refresh,
              let expiryStr, let expiryInterval = Double(expiryStr)
        else {
            Log.info("No valid stored tokens found")
            return
        }

        let expiry = Date(timeIntervalSince1970: expiryInterval)
        let now = Date()
        Log.info("Token expiry: \(expiry), now: \(now), valid: \(now < expiry)")
        refreshToken = refresh

        if now < expiry {
            Log.info("Stored token still valid (expires \(expiry))")
            accessToken = token
            tokenExpiry = expiry
            isAuthenticated = true
            startPolling()
            Task { await loadPlaylists() }
        } else {
            // Token expired — try a single refresh before declaring authenticated
            Log.info("Stored token expired, attempting refresh")
            Task {
                do {
                    let response = try await authService.refreshToken(refresh)
                    Log.info("Token refresh on startup successful")
                    saveTokens(response)
                    isAuthenticated = true
                    consecutiveRefreshFailures = 0
                    startPolling()
                    await loadPlaylists()
                } catch {
                    Log.error("Token refresh on startup failed: \(error)")
                    KeychainService.deleteAll()
                    refreshToken = nil
                    statusMessage = "Session expired — please sign in again"
                }
            }
        }
    }

    private func clearStatusAfterDelay() {
        Task {
            try? await Task.sleep(for: .seconds(3))
            statusMessage = nil
        }
    }

    enum TokenError: Error {
        case noRefreshToken
        case refreshFailed
    }
}
