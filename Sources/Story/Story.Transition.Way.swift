extension Story.Transition {

    public enum Way: Sendable, Hashable, CaseIterable {
        case drains
        case holds
        case washes
    }
}

extension Story.Transition.Way {

    public var whole: Bool { self == .washes }

    public var travels: Bool { self == .drains }
}
