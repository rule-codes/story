#if Command
    import Story
    import Synchronization

    extension Story.Command {
        final class Once<Value: Sendable>: Sendable {
            // swift-linter:disable:next lock without reason
            // REASON: made once from the synchronous sound closures of Story.Film, which run on any thread; no await inside.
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
