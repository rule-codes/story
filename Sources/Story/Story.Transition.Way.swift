extension Story.Transition {

    /// A way one passage gives way to the next. A beat names the way it leaves by, or its place does; the passage
    /// that follows comes in by the same way.
    public enum Way: Sendable, Hashable, CaseIterable {
        /// The washes sink back into the paper and the ink goes with them; the next passage's washes spread from
        /// their drops. What a place marks as staying is whole until the rest has gone, and then goes whole.
        case drains
        /// What a place marks as staying is held: it is whole on the last frame, and what the next place marks as
        /// staying is whole on its first. The rest drains around it and the next passage's spreads around it, and
        /// the painting does not travel.
        case holds
        /// The passage is whole and at rest until its last frame, and the next is washed over it down the page.
        case washes
    }
}

extension Story.Transition.Way {

    /// Whether a passage that leaves this way is whole on its last frame, nothing of it sunk or faded.
    public var whole: Bool { self == .washes }

    /// Whether the painting travels as a passage comes or leaves this way.
    public var travels: Bool { self == .drains }
}
