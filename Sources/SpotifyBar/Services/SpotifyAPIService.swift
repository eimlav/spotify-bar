import Foundation

actor SpotifyAPIService {
    private let baseURL = "https://api.spotify.com/v1"

    func getCurrentlyPlaying(accessToken: String) async throws -> Track? {
        let data = try await request(path: "/me/player/currently-playing", accessToken: accessToken)
        guard !data.isEmpty else { return nil }

        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let isPlaying = json["is_playing"] as? Bool, isPlaying,
              let item = json["item"] as? [String: Any],
              let id = item["id"] as? String,
              let uri = item["uri"] as? String,
              let name = item["name"] as? String,
              let artists = item["artists"] as? [[String: Any]],
              let artistName = artists.first?["name"] as? String,
              let album = item["album"] as? [String: Any],
              let albumName = album["name"] as? String
        else { return nil }

        // Extract smallest artwork URL (64px) for menu bar use
        var artworkURL: String? = nil
        if let images = album["images"] as? [[String: Any]], !images.isEmpty {
            // Spotify returns images sorted largest first; pick the smallest
            artworkURL = images.last?["url"] as? String
        }

        return Track(id: id, uri: uri, name: name, artist: artistName, album: albumName, artworkURL: artworkURL)
    }

    func getMyPlaylists(accessToken: String, limit: Int = 10, offset: Int = 0) async throws -> [Playlist] {
        let data = try await request(path: "/me/playlists?limit=\(limit)&offset=\(offset)", accessToken: accessToken)
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let items = json["items"] as? [[String: Any]]
        else { return [] }

        return items.compactMap { item in
            guard let id = item["id"] as? String,
                  let name = item["name"] as? String
            else { return nil }
            let isPublic = item["public"] as? Bool ?? false
            let itemsInfo = item["items"] as? [String: Any]
            let trackCount = itemsInfo?["total"] as? Int ?? 0
            return Playlist(id: id, name: name, isPublic: isPublic, trackCount: trackCount)
        }
    }

    func getAllMyPlaylists(accessToken: String) async throws -> [Playlist] {
        var all: [Playlist] = []
        var offset = 0
        let limit = 50
        while true {
            let batch = try await getMyPlaylists(accessToken: accessToken, limit: limit, offset: offset)
            all.append(contentsOf: batch)
            if batch.count < limit { break }
            offset += limit
        }
        return all
    }

    func addTrackToPlaylist(accessToken: String, playlistId: String, trackURI: String) async throws {
        var req = URLRequest(url: URL(string: "\(baseURL)/playlists/\(playlistId)/items")!)
        req.httpMethod = "POST"
        req.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try JSONSerialization.data(withJSONObject: ["uris": [trackURI]])

        let (data, response) = try await URLSession.shared.data(for: req)
        guard let http = response as? HTTPURLResponse, (200...201).contains(http.statusCode) else {
            let statusCode = (response as? HTTPURLResponse)?.statusCode ?? -1
            let body = String(data: data, encoding: .utf8) ?? "<no body>"
            Log.error("addTrackToPlaylist failed [\(statusCode)]: \(body)")
            throw SpotifyAPIError.addTrackFailed(statusCode: statusCode, body: body)
        }
    }

    private func request(path: String, accessToken: String) async throws -> Data {
        var req = URLRequest(url: URL(string: "\(baseURL)\(path)")!)
        req.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        let (data, response) = try await URLSession.shared.data(for: req)
        if let http = response as? HTTPURLResponse, http.statusCode == 401 {
            let body = String(data: data, encoding: .utf8) ?? "<no body>"
            Log.error("API 401 on \(path): \(body)")
            throw SpotifyAPIError.unauthorized
        }
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            let body = String(data: data, encoding: .utf8) ?? "<no body>"
            Log.error("API error [\(http.statusCode)] on \(path): \(body)")
            throw SpotifyAPIError.httpError(statusCode: http.statusCode, body: body)
        }
        return data
    }

    enum SpotifyAPIError: Error, LocalizedError {
        case unauthorized
        case addTrackFailed(statusCode: Int, body: String)
        case httpError(statusCode: Int, body: String)

        var errorDescription: String? {
            switch self {
            case .unauthorized: return "Unauthorized (401)"
            case .addTrackFailed(let code, let body): return "Add track failed [\(code)]: \(body)"
            case .httpError(let code, let body): return "HTTP \(code): \(body)"
            }
        }
    }
}
