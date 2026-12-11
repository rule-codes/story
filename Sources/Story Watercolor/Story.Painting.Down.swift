#if Watercolor
    import Dependency
    import Story

    extension Story.Painting {

        enum Down {}
    }

    extension Story.Painting.Down: Dependency::Dependency<Never>.Key {
        static let liveValue = false
    }
#endif
