extension Story.Read {

    public enum Error: Swift.Error, Sendable, Hashable {
        case missing([Swift.String])
        case order(Swift.String)
        case mark(Swift.String)
    }
}
