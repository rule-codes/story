extension Story {

    /// A turn of some place, held without its type: a scene of any place carries its turns as these, and a place
    /// asks a moment for its own by value.
    public struct Turn: Sendable {
        public let value: any Hashable & Sendable

        public init(_ value: some Hashable & Sendable) {
            self.value = value
        }
    }
}

extension Story.Turn: Hashable {
    public static func == (first: Self, second: Self) -> Bool {
        AnyHashable(first.value) == AnyHashable(second.value)
    }

    public func hash(into hasher: inout Hasher) {
        value.hash(into: &hasher)
    }
}
