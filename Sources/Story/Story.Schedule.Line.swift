public import Rational

extension Story.Schedule {

    /// A line a beat says, laid over the instants of the film it is heard: the slice of the narration take it is
    /// cut from, nil where the film follows its read, and its words.
    public struct Line: Sendable, Hashable {
        public var take: Range<Rational>?
        public var words: [Swift.String]

        public init(take: Range<Rational>?, words: [Swift.String]) {
            self.take = take
            self.words = words
        }
    }
}
