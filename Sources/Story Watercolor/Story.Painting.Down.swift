#if Watercolor
    import Dependency
    import Story

    extension Story.Painting {

        /// The key of whether the painting of a place is set down at once: true inside an undrawn place's making.
        enum Down {}
    }

    extension Story.Painting.Down: Dependency::Dependency<Never>.Key {
        static let liveValue = false
    }
#endif
