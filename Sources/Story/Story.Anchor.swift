public import Ordinal
public import Rational

extension Story {

    /// Where in a recorded read something happens: a mark the film's words put on a word, the start or end of a
    /// paragraph, the start or end of a word of it, or an instant of the film itself, each moved by a delay in
    /// seconds.
    public struct Anchor: Sendable, Hashable {
        /// The mark this anchor names, found in the film's words, or `nil` where the anchor says where itself.
        public var mark: Swift.String?
        /// The paragraph of the read, or `nil` for the film's own clock.
        public var paragraph: Ordinal?
        /// The word meant, as written and compared by its letters alone, or `nil` for the paragraph itself.
        public var word: Swift.String?
        /// Which of the word's occurrences in the paragraph, counted from zero.
        public var occurrence: Ordinal
        /// Whether the start of the word, or of the paragraph where no word is named, is meant rather than its end.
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

    /// The mark `name` of the film's words, moved by `delay` seconds.
    public static func mark(_ name: Swift.String, delay: Rational = .zero) -> Self {
        Self(mark: name, paragraph: nil, delay: delay)
    }

    /// `delay` seconds into the film.
    public static func film(_ delay: Rational = .zero) -> Self {
        Self(paragraph: nil, delay: delay)
    }

    /// The start of `paragraph`, moved by `delay` seconds.
    public static func start(_ paragraph: Ordinal, delay: Rational = .zero) -> Self {
        Self(paragraph: paragraph, before: true, delay: delay)
    }

    /// The end of `paragraph`, the end of its last word, moved by `delay` seconds.
    public static func end(_ paragraph: Ordinal, delay: Rational = .zero) -> Self {
        Self(paragraph: paragraph, delay: delay)
    }

    /// The end of `word` in `paragraph`, its `occurrence`th time there, moved by `delay` seconds.
    public static func after(_ word: Swift.String, in paragraph: Ordinal, occurrence: Ordinal = 0, delay: Rational = .zero) -> Self {
        Self(paragraph: paragraph, word: word, occurrence: occurrence, delay: delay)
    }

    /// A word compared by its letters alone, in lower case.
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
