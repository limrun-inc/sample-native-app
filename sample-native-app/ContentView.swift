import SwiftUI

/// Switches between the start, game and game over screens.
struct ContentView: View {
    @State private var game = GameModel()
    @AppStorage("timeLimit") private var timeLimit: TimeLimit = .three

    var body: some View {
        ZStack {
            GameBackground()

            switch game.phase {
            case .ready:
                StartView(timeLimit: $timeLimit) {
                    game.start(with: timeLimit)
                }
                .transition(.blurReplace)
            case .playing:
                GameView(game: game)
                    .transition(.opacity)
            case .gameOver:
                GameOverView(score: game.score, timeLimit: game.timeLimit) {
                    game.returnToStart()
                }
                .transition(.blurReplace)
            }
        }
        .animation(.smooth(duration: 0.45), value: game.phase)
        .sensoryFeedback(.error, trigger: game.phase) { _, newPhase in
            newPhase == .gameOver
        }
    }
}

/// A quiet backdrop with a soft accent glow that adapts to light and dark mode.
struct GameBackground: View {
    var body: some View {
        Color(.systemBackground)
            .overlay(alignment: .top) {
                RadialGradient(
                    colors: [Color.accentColor.opacity(0.14), .clear],
                    center: .top,
                    startRadius: 0,
                    endRadius: 520
                )
            }
            .ignoresSafeArea()
    }
}

/// Centers its content in the available space and scrolls only when the
/// content does not fit, as in landscape or at large Dynamic Type sizes.
struct CenteredScrollView<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                content
                    .padding(24)
                    .frame(maxWidth: 440)
                    .frame(maxWidth: .infinity, minHeight: proxy.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
    }
}

#Preview {
    ContentView()
}
