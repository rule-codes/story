public import Rational

extension Story.Title {
    /// When the words are shown: fading in from a moment of the passage, or fading out before its end. In a
    /// passage that leaves whole, washed over, words that would fade out stay to its last frame.
    public enum Showing: Sendable {
        case fadingIn(from: Rational, over: Rational)
        case fadingOut(before: Rational, over: Rational)
    }
}

extension Story.Title.Showing {

    /// How much is shown on `stage`, all of it on a still.
    public func opacity(on stage: Story.Stage) -> Double {
        guard let t = stage.clock.instant else { return 1 }
        let shown: Double
        switch self {
        case .fadingIn(let from, let span):
            shown = Double(t - from) / Double(span)

        case .fadingOut(let before, let span):
            guard !stage.exit.whole, let length = stage.length else { return 1 }
            shown = Double(length - before - t) / Double(span)
        }
        return Swift.max(0, Swift.min(1, shown))
    }
}
