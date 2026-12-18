import CoreGraphics
import Foundation
import Testing
@testable import sample_native_app

/// A deterministic generator, so a failing case can be reproduced.
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) { state = seed }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

struct GameRulesTests {
    static let phone = CGSize(width: 361, height: 560)
    static let landscape = CGSize(width: 760, height: 260)

    static let english = Locale(identifier: "en_US")

    @Test func offersTheThreeTimeLimits() {
        #expect(TimeLimit.allCases.map(\.seconds) == [2, 3, 5])
        #expect(TimeLimit.allCases.map { $0.label(locale: Self.english) } == ["2.0s", "3.0s", "5.0s"])
    }

    @Test func labelsFollowTheLocaleNumberFormat() {
        #expect(TimeLimit.two.label(locale: Locale(identifier: "de_DE")) == "2,0s")
    }

    @Test func circleShrinksWithEveryHit() {
        var previous = GameRules.diameter(score: 0, in: Self.phone)
        for score in 1...8 {
            let diameter = GameRules.diameter(score: score, in: Self.phone)
            #expect(diameter < previous)
            previous = diameter
        }
    }

    @Test(arguments: [GameRulesTests.phone, GameRulesTests.landscape, CGSize(width: 1024, height: 1200)])
    func circleNeverShrinksBelowTheMinimum(size: CGSize) {
        for score in [0, 10, 50, 1_000, Int.max] {
            #expect(GameRules.diameter(score: score, in: size) >= GameRules.minimumDiameter)
        }
        #expect(GameRules.diameter(score: 1_000, in: size) == GameRules.minimumDiameter)
    }

    @Test func firstCircleIsCappedOnLargeScreens() {
        #expect(GameRules.diameter(score: 0, in: CGSize(width: 1024, height: 1200)) == GameRules.maximumDiameter)
    }

    @Test func circleNeverOutgrowsATinyPlayArea() {
        let tiny = CGSize(width: 30, height: 200)
        #expect(GameRules.diameter(score: 0, in: tiny) <= 30)
    }

    @Test(arguments: [GameRulesTests.phone, GameRulesTests.landscape])
    func circleStaysInsideThePlayArea(size: CGSize) {
        var generator = SeededGenerator(seed: 7)
        var position: CGPoint?
        for score in 0..<500 {
            let next = GameRules.nextUnitPosition(after: position, using: &generator)
            position = next
            let diameter = GameRules.diameter(score: score, in: size)
            let center = GameRules.center(for: next, diameter: diameter, in: size)
            let radius = diameter / 2
            #expect(center.x - radius >= 0)
            #expect(center.y - radius >= 0)
            #expect(center.x + radius <= size.width + 0.0001)
            #expect(center.y + radius <= size.height + 0.0001)
        }
    }

    @Test func cornersMapToTheEdgesOfThePlayArea() {
        let size = CGSize(width: 300, height: 500)
        #expect(GameRules.center(for: .zero, diameter: 100, in: size) == CGPoint(x: 50, y: 50))
        #expect(GameRules.center(for: CGPoint(x: 1, y: 1), diameter: 100, in: size) == CGPoint(x: 250, y: 450))
        // Out-of-range unit positions are clamped.
        #expect(GameRules.center(for: CGPoint(x: -3, y: 9), diameter: 100, in: size) == CGPoint(x: 50, y: 450))
    }

    @Test func circleMovesFarEnoughAfterEveryHit() {
        var generator = SeededGenerator(seed: 42)
        var position = GameRules.nextUnitPosition(after: nil, using: &generator)
        for _ in 0..<1_000 {
            let next = GameRules.nextUnitPosition(after: position, using: &generator)
            #expect(hypot(next.x - position.x, next.y - position.y) >= GameRules.minimumJump)
            #expect((0...1).contains(next.x) && (0...1).contains(next.y))
            position = next
        }
    }

    @Test func colorChangesAfterEveryHit() {
        var generator = SeededGenerator(seed: 3)
        var index = GameRules.nextColorIndex(after: nil, paletteCount: 10, using: &generator)
        #expect((0..<10).contains(index))
        for _ in 0..<1_000 {
            let next = GameRules.nextColorIndex(after: index, paletteCount: 10, using: &generator)
            #expect(next != index)
            #expect((0..<10).contains(next))
            index = next
        }
    }

    @Test func remainingTimeStaysWithinTheLimit() {
        let now = Date()
        #expect(GameRules.remaining(until: now.addingTimeInterval(1.5), now: now, limit: 2) == 1.5)
        #expect(GameRules.remaining(until: now.addingTimeInterval(-1), now: now, limit: 2) == 0)
        // A frame timestamp from just before the tap that reset the deadline.
        let staleFrame = now.addingTimeInterval(-0.05)
        #expect(GameRules.remaining(until: now.addingTimeInterval(5), now: staleFrame, limit: 5) == 5)
        #expect(GameRules.countdownLabel(5, locale: Self.english) == "5.0s")
    }

    @Test func countdownRoundsUpToTheNextTenth() {
        #expect(GameRules.countdownLabel(3, locale: Self.english) == "3.0s")
        #expect(GameRules.countdownLabel(1.41, locale: Self.english) == "1.5s")
        #expect(GameRules.countdownLabel(1.3, locale: Self.english) == "1.3s")
        #expect(GameRules.countdownLabel(0.01, locale: Self.english) == "0.1s")
        #expect(GameRules.countdownLabel(0, locale: Self.english) == "0.0s")
        #expect(GameRules.countdownLabel(-2, locale: Self.english) == "0.0s")
    }
}
