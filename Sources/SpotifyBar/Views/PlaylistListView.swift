import SwiftUI

struct PlaylistListView: View {
    @ObservedObject var viewModel: SpotifyBarViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Add to Playlist")
                    .font(.caption)
                    .foregroundColor(.secondary)
                Spacer()
                Button("Back") {
                    viewModel.showingPlaylists = false
                    viewModel.searchQuery = ""
                }
                .buttonStyle(.plain)
                .font(.caption)
                .foregroundColor(.blue)
            }

            TextField("Search playlists…", text: $viewModel.searchQuery)
                .textFieldStyle(.roundedBorder)
                .font(.system(size: 12))

            VStack(alignment: .leading, spacing: 2) {
                if viewModel.searchQuery.isEmpty {
                    // Show recent playlists only when not searching
                    if !viewModel.displayPlaylists.isEmpty {
                        Text("Recent")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .padding(.top, 4)

                        ForEach(viewModel.displayPlaylists) { playlist in
                            playlistRow(playlist)
                        }
                    } else {
                        Text("Loading playlists…")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .padding(.vertical, 4)
                    }
                } else {
                    // Show search results only when searching
                    if viewModel.searchResults.isEmpty {
                        Text("No playlists found")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .padding(.vertical, 4)
                    } else {
                        ForEach(viewModel.searchResults) { playlist in
                            playlistRow(playlist)
                        }
                    }
                }
            }
        }
    }

    private func playlistRow(_ playlist: Playlist) -> some View {
        Button {
            viewModel.addToPlaylist(playlist)
            viewModel.showingPlaylists = false
            viewModel.searchQuery = ""
        } label: {
            HStack {
                Text(playlist.name)
                    .lineLimit(1)
                Spacer()
                Text("\(playlist.trackCount)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding(.vertical, 4)
            .padding(.horizontal, 6)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
