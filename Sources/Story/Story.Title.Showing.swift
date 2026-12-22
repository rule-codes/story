public import Rational

extension Story.Title {
    public enum Showing: Sendable {
        case fadingIn(from: Rational, over: Rational)
        case fadingOut(before: Rational, over: Rational)
        case between(from: Rational, until: Rational, over: Rational)
        case said(from: Int?, until: Int?, over: Rational)
    }
}

extension Story.Title.Showing {

    public func opacity(on stage: Story.Stage) -> Double {
        guard let t = stage.clock.instant else { return 1 }
        let shown: Double
        switch self {
        case .fadingIn(let from, let span):
            shown = Double(t - from) / Double(span)

        case .fadingOut(let before, let span):
            guard !stage.exit.whole, let length = stage.length else { return 1 }
            shown = Double(length - before - t) / Double(span)

        case .between(let from, let until, let span):
            guard span > 0 else { return t >= from && t < until ? 1 : 0 }
            shown = Swift.min(Double(t - from), Double(until - t)) / Double(span)

        case .said(let from, let until, let span):
            let lines = stage.lines
            let start = from.map { lines.indices.contains($0) ? lines[$0].lowerBound : nil }
            let end = until.flatMap { lines.indices.contains($0) ? lines[$0].lowerBound : nil }
            if case .some(.none) = start { return 0 }
            let come = start.flatMap { $0 }.map { t >= $0 ? (span > 0 ? Double(t - $0) / Double(span) : 1) : 0 } ?? 1
            let gone = end.map { t < $0 ? (span > 0 ? Double($0 - t) / Double(span) : 1) : 0 } ?? 1
            shown = Swift.min(come, gone)
        }
        return Swift.max(0, Swift.min(1, shown))
    }
}

extension Story.Title.Showing: Swift.Equatable {}
extension Story.Title.Showing: Swift.Hashable {}
