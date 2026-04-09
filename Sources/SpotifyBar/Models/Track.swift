import Foundation

struct Track: Identifiable {
    let id: String       // Spotify track ID
    let uri: String      // spotify:track:xxx
    let name: String
    let artist: String
    let album: String
    let artworkURL: String?
}
