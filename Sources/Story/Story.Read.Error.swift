extension Story.Read {

    public enum Error: Swift.Error, Hashable {
        case missing([Swift.String])
        case order(Swift.String)
        case mark(Swift.String)
    }
}
