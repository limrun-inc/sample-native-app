import CoreGraphics
import Foundation
import Observation

nonisolated enum GamePhase: Equatable, Sendable {
    case ready
    case playing
    case gameOver
}

/// The state of one game: the phase, the score, the circle and its deadline.
///
/// The circle's position is stored in unit coordinates and its size is derived
/// from the score, so the view can lay it out in any play area size.
@Observable
final class GameModel {
    private(set) var phase: GamePhase = .ready
    private(set) var timeLimit: TimeLimit = .three
    private(set) var score = 0
    private(set) var circlePosition = CGPoint(x: 0.5, y: 0.5)
    private(set) var colorIndex = 0
    /// When the current circle expires.
    private(set) var deadline = Date.distantPast

    let paletteCount: Int

    @ObservationIgnored private var timeoutTask: Task<Void, Never>?
    /// Identifies the current circle, so a late timeout for an earlier circle
    /// never ends the game.
    @ObservationIgnored private var round = 0
    @ObservationIgnored private var generator = SystemRandomNumberGenerator()

    init(paletteCount: Int = CirclePalette.colors.count) {
        self.paletteCount = paletteCount
    }

    func start(with limit: TimeLimit, now: Date = .now) {
        timeLimit = limit
        score = 0
        circlePosition = GameRules.nextUnitPosition(after: nil, using: &generator)
        colorIndex = GameRules.nextColorIndex(after: nil, paletteCount: paletteCount, using: &generator)
        phase = .playing
        restartTimer(from: now)
        print("[speedy] started with \(limit.label) per circle")
    }

    /// Counts a tap on the circle. A tap at or after the deadline is a miss.
    func hitCircle(at now: Date = .now) {
        guard phase == .playing else { return }
        guard now < deadline else {
            endGame()
            return
        }
        score += 1
        circlePosition = GameRules.nextUnitPosition(after: circlePosition, using: &generator)
        colorIndex = GameRules.nextColorIndex(after: colorIndex, paletteCount: paletteCount, using: &generator)
        restartTimer(from: now)
        print("[speedy] hit, score \(score)")
    }

    func returnToStart() {
        cancelTimer()
        phase = .ready
    }

    private func restartTimer(from now: Date) {
        cancelTimer()
        round += 1
        let currentRound = round
        let duration = timeLimit.seconds
        deadline = now.addingTimeInterval(duration)
        timeoutTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(duration))
            guard !Task.isCancelled else { return }
            self?.timeExpired(round: currentRound)
        }
    }

    private func timeExpired(round expiredRound: Int) {
        guard phase == .playing, expiredRound == round else { return }
        endGame()
    }

    private func endGame() {
        cancelTimer()
        phase = .gameOver
        print("[speedy] game over, final score \(score)")
    }

    private func cancelTimer() {
        timeoutTask?.cancel()
        timeoutTask = nil
    }
}
