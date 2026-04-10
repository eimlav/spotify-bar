import SwiftUI

struct MenuBarView: View {
    @ObservedObject var viewModel: SpotifyBarViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if viewModel.isAuthenticated {
                if viewModel.showingSettings {
                    SettingsView(viewModel: viewModel)
                } else if viewModel.showingPlaylists {
                    PlaylistListView(viewModel: viewModel)
                } else {
                    mainView
                }
            } else {
                LoginView(viewModel: viewModel)
            }
        }
        .padding(12)
        .frame(width: 300)
    }

    @ViewBuilder
    private var mainView: some View {
        // Now Playing with artwork
        if let track = viewModel.currentTrack {
            Button {
                if let url = URL(string: track.uri) {
                    NSWorkspace.shared.open(url)
                }
            } label: {
                HStack(alignment: .top, spacing: 10) {
                    if let image = viewModel.artworkImage {
                        Image(nsImage: image)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(width: 48, height: 48)
                            .cornerRadius(6)
                    } else {
                        RoundedRectangle(cornerRadius: 6)
                            .fill(Color.secondary.opacity(0.2))
                            .frame(width: 48, height: 48)
                            .overlay(Text("♫").font(.title2))
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Now Playing")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text(track.name)
                            .font(.headline)
                            .lineLimit(1)
                        Text("\(track.artist) — \(track.album)")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        } else {
            Text("Nothing playing")
                .foregroundColor(.secondary)
        }

        // Status message
        if let status = viewModel.statusMessage {
            Text(status)
                .font(.caption)
                .foregroundColor(.green)
                .padding(.top, 4)
        }

        Divider()
            .padding(.vertical, 8)

        // Menu items
        menuItem("Add to Playlist…", icon: "text.badge.plus") {
            viewModel.showingPlaylists = true
        }
        .disabled(viewModel.currentTrack == nil)

        menuItem("⚙️ Settings", icon: nil) {
            viewModel.showingSettings = true
        }
    }

    private func menuItem(_ title: String, icon: String?, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let icon = icon {
                    Image(systemName: icon)
                        .frame(width: 16)
                }
                Text(title)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            .padding(.vertical, 6)
            .padding(.horizontal, 8)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
