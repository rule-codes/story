#if Command
    import Story
    import Synchronization

    extension Story.Command {
        /// A value made once and kept: the first to ask makes it, and everyone after is given what was made. A
        /// making that fails is tried again by the next to ask.
        final class Once<Value: Sendable>: Sendable {
            private let kept = Mutex<Value?>(nil)

            init() {}
        }
    }

    extension Story.Command.Once {

        func made<Failure: Swift.Error>(_ make: () throws(Failure) -> Value) throws(Failure) -> Value {
            try kept.withLock { (kept: inout Value?) throws(Failure) -> Value in
                if let kept { return kept }
                let value = try make()
                kept = value
                return value
            }
        }
    }
#endif
