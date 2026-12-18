import SwiftUI

/// The circle colors. Each hit picks a different one.
enum CirclePalette {
    static let colors: [Color] = [
        .blue, .pink, .orange, .green, .purple, .teal, .indigo, .red, .mint, .cyan,
    ]

    static func color(at index: Int) -> Color {
        colors[((index % colors.count) + colors.count) % colors.count]
    }
}

struct GameView: View {
    let game: GameModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 0) {
            ScoreboardView(game: game)
                .frame(maxWidth: 600)
                .padding(.horizontal, 16)
                .padding(.top, 8)

            GeometryReader { proxy in
                let size = proxy.size
                let diameter = GameRules.diameter(score: game.score, in: size)
                TargetCircle(color: CirclePalette.color(at: game.colorIndex), diameter: diameter) {
                    game.hitCircle()
                }
                .position(GameRules.center(for: game.circlePosition, diameter: diameter, in: size))
                .animation(circleAnimation, value: game.score)
            }
            .padding(16)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("playArea")
        }
        .sensoryFeedback(.impact(weight: .light), trigger: game.score) { oldScore, newScore in
            newScore > oldScore
        }
    }

    private var circleAnimation: Animation {
        reduceMotion ? .easeInOut(duration: 0.2) : .spring(duration: 0.35, bounce: 0.25)
    }
}

/// The score and a live countdown for the current circle.
private struct ScoreboardView: View {
    let game: GameModel

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { context in
            let limit = game.timeLimit.seconds
            let remaining = GameRules.remaining(until: game.deadline, now: context.date, limit: limit)
            let fraction = remaining / limit
            let isRunningOut = fraction <= 0.3

            VStack(spacing: 12) {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Score")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                        Text(game.score, format: .number)
                            .font(.title.bold())
                            .fontDesign(.rounded)
                            .monospacedDigit()
                            .contentTransition(.numericText(value: Double(game.score)))
                            .animation(.snappy, value: game.score)
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Score")
                    .accessibilityValue(Text(game.score, format: .number))
                    .accessibilityIdentifier("score")

                    Spacer()

                    VStack(alignment: .trailing, spacing: 2) {
                        Text("Time Left")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                        Text(GameRules.countdownLabel(remaining))
                            .font(.title.bold())
                            .fontDesign(.rounded)
                            .monospacedDigit()
                            .foregroundStyle(isRunningOut ? Color.red : Color.primary)
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Time left")
                    .accessibilityValue(GameRules.countdownLabel(remaining))
                    .accessibilityIdentifier("timeLeft")
                }

                ProgressView(value: fraction)
                    .tint(isRunningOut ? Color.red : Color.accentColor)
                    .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .glassEffect(.regular, in: .rect(cornerRadius: 24))
    }
}

/// The circle to tap.
private struct TargetCircle: View {
    let color: Color
    let diameter: CGFloat
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Circle()
                .fill(color)
                .overlay {
                    Circle().fill(
                        LinearGradient(
                            colors: [.white.opacity(0.35), .white.opacity(0)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                }
                .shadow(color: color.opacity(0.4), radius: 12, y: 6)
                .frame(width: diameter, height: diameter)
                .contentShape(Circle())
        }
        .buttonStyle(PressableCircleStyle())
        .accessibilityLabel("Circle")
        .accessibilityIdentifier("circle")
    }
}

/// Shrinks the circle slightly while it is pressed.
private struct PressableCircleStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.92 : 1)
            .animation(.snappy(duration: 0.15), value: configuration.isPressed)
    }
}

#Preview {
    let game = GameModel()
    GameView(game: game)
        .background(GameBackground())
        .onAppear { game.start(with: .five) }
}
