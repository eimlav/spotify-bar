import SwiftUI

struct LoginView: View {
    @ObservedObject var viewModel: SpotifyBarViewModel

    var body: some View {
        VStack(spacing: 12) {
            Text("SpotifyBar")
                .font(.headline)
            Text("Sign in to see what's playing and add songs to playlists.")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)

            Button("Sign in to Spotify") {
                viewModel.authenticate()
            }
            .buttonStyle(.borderedProminent)

            if let status = viewModel.statusMessage {
                Text(status)
                    .font(.caption)
                    .foregroundColor(.red)
            }

            Divider()

            Button("Quit") {
                NSApplication.shared.terminate(nil)
            }
        }
    }
}
