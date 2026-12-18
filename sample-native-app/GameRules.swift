import CoreGraphics
import Foundation

/// The time the player has to tap each circle.
nonisolated enum TimeLimit: Int, CaseIterable, Identifiable, Sendable {
    case two = 2
    case three = 3
    case five = 5

    var id: Int { rawValue }

    var seconds: TimeInterval { TimeInterval(rawValue) }

    /// The label shown on the start screen, such as "2.0s" (or "2,0s" in
    /// locales that use a decimal comma).
    var label: String { label(locale: .autoupdatingCurrent) }

    func label(locale: Locale) -> String {
        GameRules.secondsLabel(seconds, locale: locale)
    }
}

/// The game's rules, kept free of UI state so the unit tests can call them
/// directly. The app target isolates code to the main actor by default;
/// `nonisolated` lets the tests call these from any context.
nonisolated enum GameRules {
    /// Apple's minimum comfortable hit target is 44×44 points, so the circle
    /// never shrinks below it.
    static let minimumDiameter: CGFloat = 44
    /// The first circle never grows past this, even on a large iPad.
    static let maximumDiameter: CGFloat = 150
    /// The first circle's diameter as a share of the play area's short side.
    static let initialFraction: CGFloat = 0.4
    /// Each hit multiplies the diameter by this factor.
    static let shrinkFactor: CGFloat = 0.9
    /// The smallest jump between two positions, in unit coordinates, so the
    /// circle visibly moves after every hit.
    static let minimumJump: CGFloat = 0.3

    /// The circle's diameter after `score` hits in a play area of `size`.
    ///
    /// The result is never below `minimumDiameter` and never wider or taller
    /// than the play area, so the whole circle always fits inside it.
    static func diameter(score: Int, in size: CGSize) -> CGFloat {
        let shortSide = max(0, min(size.width, size.height))
        let initial = min(maximumDiameter, shortSide * initialFraction)
        let shrunk = initial * pow(shrinkFactor, CGFloat(max(0, score)))
        return min(max(shrunk, minimumDiameter), shortSide)
    }

    /// The circle's center for a unit position (both coordinates in 0...1).
    ///
    /// The unit position spans only the space the circle can occupy, so the
    /// circle stays inside the play area for any diameter that fits and keeps
    /// its relative place when the area changes size, as on rotation.
    static func center(for unitPosition: CGPoint, diameter: CGFloat, in size: CGSize) -> CGPoint {
        let radius = diameter / 2
        let freeWidth = max(0, size.width - diameter)
        let freeHeight = max(0, size.height - diameter)
        return CGPoint(
            x: radius + clampedUnit(unitPosition.x) * freeWidth,
            y: radius + clampedUnit(unitPosition.y) * freeHeight
        )
    }

    /// A random unit position at least `minimumJump` away from `previous`.
    static func nextUnitPosition(
        after previous: CGPoint?,
        using generator: inout some RandomNumberGenerator
    ) -> CGPoint {
        for _ in 0..<16 {
            let candidate = CGPoint(
                x: CGFloat.random(in: 0...1, using: &generator),
                y: CGFloat.random(in: 0...1, using: &generator)
            )
            guard let previous else { return candidate }
            if distance(candidate, previous) >= minimumJump {
                return candidate
            }
        }
        // Practically unreachable; the farthest corner is always far enough.
        let corners = [CGPoint(x: 0, y: 0), CGPoint(x: 1, y: 0), CGPoint(x: 0, y: 1), CGPoint(x: 1, y: 1)]
        let origin = previous ?? CGPoint(x: 0.5, y: 0.5)
        return corners.max { distance($0, origin) < distance($1, origin) }!
    }

    /// A random palette index that always differs from `current`.
    static func nextColorIndex(
        after current: Int?,
        paletteCount: Int,
        using generator: inout some RandomNumberGenerator
    ) -> Int {
        precondition(paletteCount > 1, "The palette needs at least two colors")
        guard let current else {
            return Int.random(in: 0..<paletteCount, using: &generator)
        }
        let normalized = ((current % paletteCount) + paletteCount) % paletteCount
        let offset = Int.random(in: 1..<paletteCount, using: &generator)
        return (normalized + offset) % paletteCount
    }

    /// The seconds left before `deadline`, within 0...limit.
    ///
    /// The cap matters because a frame's timestamp can be slightly older than
    /// the tap that just reset the deadline.
    static func remaining(until deadline: Date, now: Date, limit: TimeInterval) -> TimeInterval {
        min(max(0, deadline.timeIntervalSince(now)), limit)
    }

    /// The countdown text, such as "1.4s". Rounds up to the next tenth so it
    /// reads "0.0s" only once time has actually run out.
    static func countdownLabel(_ remaining: TimeInterval, locale: Locale = .autoupdatingCurrent) -> String {
        secondsLabel((max(0, remaining) * 10).rounded(.up) / 10, locale: locale)
    }

    /// Seconds with one decimal, in the user's number format.
    static func secondsLabel(_ seconds: TimeInterval, locale: Locale = .autoupdatingCurrent) -> String {
        seconds.formatted(.number.precision(.fractionLength(1)).locale(locale)) + "s"
    }

    private static func clampedUnit(_ value: CGFloat) -> CGFloat {
        min(max(value, 0), 1)
    }

    private static func distance(_ a: CGPoint, _ b: CGPoint) -> CGFloat {
        hypot(a.x - b.x, a.y - b.y)
    }
}
