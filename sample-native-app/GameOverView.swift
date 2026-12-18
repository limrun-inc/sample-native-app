import SwiftUI

struct GameOverView: View {
    let score: Int
    let timeLimit: TimeLimit
    let retry: () -> Void

    @ScaledMetric(relativeTo: .largeTitle) private var scoreSize: CGFloat = 88
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @State private var appeared = false

    /// In landscape on iPhone, the layout tightens so everything fits.
    private var isCompactHeight: Bool { verticalSizeClass == .compact }

    var body: some View {
        CenteredScrollView {
            VStack(spacing: isCompactHeight ? 16 : 32) {
                if !isCompactHeight {
                    Image(systemName: "stopwatch.fill")
                        .font(.system(size: 56))
                        .foregroundStyle(.tint)
                        .symbolEffect(.bounce, value: appeared)
                        .accessibilityHidden(true)
                }

                VStack(spacing: 8) {
                    Text("Time’s Up!")
                        .font(.largeTitle.bold())
                        .fontDesign(.rounded)
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityIdentifier("gameOverTitle")
                    Text("You missed the circle.")
                        .font(.body)
                        .foregroundStyle(.secondary)
                }
                .multilineTextAlignment(.center)

                VStack(spacing: 4) {
                    Text("Final Score")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Text(score, format: .number)
                        .font(.system(size: isCompactHeight ? scoreSize * 0.7 : scoreSize, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .minimumScaleFactor(0.5)
                        .lineLimit(1)
                    Text("\(timeLimit.label) per circle")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Final score")
                .accessibilityValue(Text(score, format: .number))
                .accessibilityHint("\(timeLimit.label) per circle")
                .accessibilityIdentifier("finalScore")

                Button(action: retry) {
                    Label("Retry", systemImage: "arrow.counterclockwise")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.glassProminent)
                .controlSize(.large)
                .accessibilityIdentifier("retryButton")
            }
        }
        .onAppear { appeared = true }
    }
}

#Preview {
    GameOverView(score: 12, timeLimit: .three) {}
        .background(GameBackground())
}
