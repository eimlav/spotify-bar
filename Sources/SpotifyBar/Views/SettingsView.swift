import SwiftUI

struct SettingsView: View {
    @ObservedObject var viewModel: SpotifyBarViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Settings")
                    .font(.caption)
                    .foregroundColor(.secondary)
                Spacer()
                Button("Back") {
                    viewModel.showingSettings = false
                }
                .buttonStyle(.plain)
                .font(.caption)
                .foregroundColor(.blue)
            }

            Divider()
                .padding(.vertical, 4)

            Button {
                viewModel.signOut()
            } label: {
                HStack {
                    Image(systemName: "rectangle.portrait.and.arrow.right")
                        .frame(width: 16)
                    Text("Sign Out")
                    Spacer()
                }
                .padding(.vertical, 6)
                .padding(.horizontal, 8)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Button {
                NSApplication.shared.terminate(nil)
            } label: {
                HStack {
                    Image(systemName: "power")
                        .frame(width: 16)
                    Text("Quit SpotifyBar")
                    Spacer()
                }
                .padding(.vertical, 6)
                .padding(.horizontal, 8)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }
}
