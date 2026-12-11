#if Command
    import Story
    import Synchronization

    extension Story.Command {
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
