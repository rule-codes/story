#if Watercolor
    public import Story

    extension Story.Stage {

        public enum Washes: Sendable, Hashable {
            case kept
            case released
        }
    }
#endif
