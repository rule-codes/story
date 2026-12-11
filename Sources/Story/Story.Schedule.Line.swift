public import Rational

extension Story.Schedule {

    public struct Line: Sendable, Hashable {
        public var take: Range<Rational>?
        public var words: [Swift.String]

        public init(take: Range<Rational>?, words: [Swift.String]) {
            self.take = take
            self.words = words
        }
    }
}
