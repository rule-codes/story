#if Command
    public import Story

    extension Story.Command {
        public enum Caching: Sendable, Equatable {
            case cached
            case uncached
        }
    }

    extension Story.Command.Caching {
        init(cached: Swift.Bool) {
            self = cached ? .cached : .uncached
        }
    }
#endif
