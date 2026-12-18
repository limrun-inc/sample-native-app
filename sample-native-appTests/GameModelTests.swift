import CoreGraphics
import Foundation
import Testing
@testable import sample_native_app

@MainActor
struct GameModelTests {
    @Test func startsOnTheStartScreen() {
        let game = GameModel()
        #expect(game.phase == .ready)
        #expect(game.score == 0)
    }

    @Test func startBeginsACountdownWithTheChosenLimit() {
        let game = GameModel()
        let now = Date()
        game.start(with: .two, now: now)
        #expect(game.phase == .playing)
        #expect(game.timeLimit == .two)
        #expect(game.score == 0)
        #expect(game.deadline == now.addingTimeInterval(2))
        #expect((0...1).contains(game.circlePosition.x) && (0...1).contains(game.circlePosition.y))
        #expect((0..<game.paletteCount).contains(game.colorIndex))
    }

    @Test func hitInTimeScoresMovesRecolorsAndResetsTheTimer() {
        let game = GameModel()
        let start = Date()
        game.start(with: .three, now: start)
        let position = game.circlePosition
        let color = game.colorIndex

        let hitTime = start.addingTimeInterval(2.5)
        game.hitCircle(at: hitTime)

        #expect(game.phase == .playing)
        #expect(game.score == 1)
        #expect(game.colorIndex != color)
        #expect(hypot(game.circlePosition.x - position.x, game.circlePosition.y - position.y) >= GameRules.minimumJump)
        #expect(game.deadline == hitTime.addingTimeInterval(3))
    }

    @Test func hitAfterTheDeadlineEndsTheGame() {
        let game = GameModel()
        let start = Date()
        game.start(with: .two, now: start)
        game.hitCircle(at: start.addingTimeInterval(1))
        game.hitCircle(at: start.addingTimeInterval(3.01))
        #expect(game.phase == .gameOver)
        #expect(game.score == 1)
    }

    @Test func hitExactlyAtTheDeadlineIsAMiss() {
        let game = GameModel()
        let start = Date()
        game.start(with: .two, now: start)
        game.hitCircle(at: start.addingTimeInterval(2))
        #expect(game.phase == .gameOver)
        #expect(game.score == 0)
    }

    @Test func hitsOutsideAGameAreIgnored() {
        let game = GameModel()
        game.hitCircle()
        #expect(game.phase == .ready)
        #expect(game.score == 0)
    }

    @Test func runningOutOfTimeEndsTheGame() async throws {
        let game = GameModel()
        game.start(with: .two)
        game.hitCircle()
        try await Task.sleep(for: .seconds(3))
        #expect(game.phase == .gameOver)
        #expect(game.score == 1)
    }

    @Test func aHitResetsTheCountdown() async throws {
        let game = GameModel()
        game.start(with: .two)
        try await Task.sleep(for: .seconds(1.2))
        game.hitCircle()
        // Past the first circle's deadline, but within the second one's.
        try await Task.sleep(for: .seconds(1.2))
        #expect(game.phase == .playing)
        #expect(game.score == 1)
    }

    @Test func retryReturnsToTheStartScreen() {
        let game = GameModel()
        let start = Date()
        game.start(with: .two, now: start)
        game.hitCircle(at: start.addingTimeInterval(5))
        #expect(game.phase == .gameOver)

        game.returnToStart()
        #expect(game.phase == .ready)

        game.start(with: .five)
        #expect(game.phase == .playing)
        #expect(game.score == 0)
        #expect(game.timeLimit == .five)
    }
}
