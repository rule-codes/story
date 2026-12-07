#if Watercolor
    import Dependency
    import Story
    import Watercolor

    extension Story.Painting {

        /// The key of the paper and ink a frame is painted with.
        enum Medium {}
    }

    extension Story.Painting.Medium: Dependency::Dependency<Never>.Key {
        static let liveValue = Watercolor.Medium(paper: Picture.Color(hex: 0xFFFFFF), ink: Picture.Color(hex: 0x000000), glow: [])
    }
#endif
