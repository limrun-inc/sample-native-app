import SwiftUI

struct StartView: View {
    @Binding var timeLimit: TimeLimit
    let start: () -> Void

    @Environment(\.verticalSizeClass) private var verticalSizeClass

    /// In landscape on iPhone, the decoration gives way so everything fits.
    private var isCompactHeight: Bool { verticalSizeClass == .compact }

    var body: some View {
        CenteredScrollView {
            VStack(spacing: isCompactHeight ? 20 : 36) {
                if !isCompactHeight {
                    HeroCircles()
                }

                VStack(spacing: 10) {
                    Text("Speedy Circles")
                        .font(.largeTitle.bold())
                        .fontDesign(.rounded)
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityIdentifier("title")
                    Text("Tap each circle before time runs out. Every hit makes the next one smaller.")
                        .font(.body)
                        .foregroundStyle(.secondary)
                }
                .multilineTextAlignment(.center)

                VStack(alignment: .leading, spacing: 10) {
                    Text("Time per circle")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Picker("Time per circle", selection: $timeLimit) {
                        ForEach(TimeLimit.allCases) { limit in
                            Text(limit.label).tag(limit)
                        }
                    }
                    .pickerStyle(.segmented)
                    .accessibilityIdentifier("timeLimitPicker")
                }

                Button(action: start) {
                    Text("Start")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.glassProminent)
                .controlSize(.large)
                .accessibilityIdentifier("startButton")
            }
        }
    }
}

/// Three circles that shrink from left to right, hinting at the game.
private struct HeroCircles: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let circles: [(color: Color, diameter: CGFloat)] = [
        (.blue, 76), (.pink, 56), (.orange, 40),
    ]

    var body: some View {
        HStack(spacing: 14) {
            ForEach(circles.indices, id: \.self) { index in
                let circle = circles[index]
                Circle()
                    .fill(circle.color.gradient)
                    .frame(width: circle.diameter, height: circle.diameter)
                    .shadow(color: circle.color.opacity(0.35), radius: 10, y: 5)
                    .phaseAnimator([false, true]) { view, raised in
                        view.offset(y: raised && !reduceMotion ? -8 : 0)
                    } animation: { _ in
                        .easeInOut(duration: 1.1).delay(Double(index) * 0.18)
                    }
            }
        }
        .frame(height: 96)
        .accessibilityHidden(true)
    }
}

#Preview {
    StartView(timeLimit: .constant(.three)) {}
        .background(GameBackground())
}
