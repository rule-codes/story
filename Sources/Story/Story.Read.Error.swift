extension Story.Read {

    /// Why a film could not be laid as its read was recorded.
    public enum Error: Swift.Error, Sendable, Hashable {
        /// Anchors the read does not have, each named by its beat.
        case missing([Swift.String])
        /// The beat that starts no later than the one before it.
        case order(Swift.String)
        /// The mark the film's words name twice.
        case mark(Swift.String)
    }
}
