import SwiftUI

@main
struct SpotifyBarApp: App {
    @StateObject private var viewModel = SpotifyBarViewModel()

    var body: some Scene {
        MenuBarExtra {
            MenuBarView(viewModel: viewModel)
        } label: {
            Text(viewModel.menuBarTitle)
        }
        .menuBarExtraStyle(.window)
    }
}
