extension Story.Title {
    public struct Line: Sendable {
        public var text: Swift.String
        public var size: Double
        public var baseline: Double

        public init(_ text: Swift.String, size: Double, baseline: Double) {
            self.text = text
            self.size = size
            self.baseline = baseline
        }
    }
}

extension Story.Title.Line: Swift.Equatable {}
extension Story.Title.Line: Swift.Hashable {}
