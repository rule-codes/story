public import Ordinal
public import Rational

extension Story {

    public struct Anchor: Sendable, Hashable {
        public var mark: Swift.String?
        public var paragraph: Ordinal?
        public var word: Swift.String?
        public var occurrence: Ordinal
        public var before: Bool
        public var delay: Rational

        public init(
            mark: Swift.String? = nil,
            paragraph: Ordinal?,
            word: Swift.String? = nil,
            occurrence: Ordinal = 0,
            before: Bool = false,
            delay: Rational = .zero
        ) {
            self.mark = mark
            self.paragraph = paragraph
            self.word = word
            self.occurrence = occurrence
            self.before = before
            self.delay = delay
        }
    }
}

extension Story.Anchor {

    public static func mark(_ name: Swift.String, delay: Rational = .zero) -> Self {
        Self(mark: name, paragraph: nil, delay: delay)
    }

    public static func film(_ delay: Rational = .zero) -> Self {
        Self(paragraph: nil, delay: delay)
    }

    public static func start(_ paragraph: Ordinal, delay: Rational = .zero) -> Self {
        Self(paragraph: paragraph, before: true, delay: delay)
    }

    public static func end(_ paragraph: Ordinal, delay: Rational = .zero) -> Self {
        Self(paragraph: paragraph, delay: delay)
    }

    public static func after(_ word: Swift.String, in paragraph: Ordinal, occurrence: Ordinal = 0, delay: Rational = .zero) -> Self {
        Self(paragraph: paragraph, word: word, occurrence: occurrence, delay: delay)
    }

    public static func plain(_ word: Swift.String) -> Swift.String {
        Swift.String(word.lowercased().filter(\.isLetter))
    }
}

extension Story.Anchor: CustomStringConvertible {
    public var description: Swift.String {
        if let mark { return "mark {\(mark)}" }
        guard let paragraph else { return "\(delay) s into the film" }
        let named = word.map { (before ? "before " : "") + "\"\($0)\"" + (occurrence > 0 ? " (\(occurrence.successor.saturating()))" : "") }
        return (named ?? (before ? "start" : "end")) + " in paragraph \(paragraph)"
    }
}
