#if Watercolor
    import Story
    public import Dependencies
    public import Watercolor

    extension __DependencyValues {

        /// The paper and ink the frame is painted with.
        public var medium: Watercolor.Medium {
            get { self[Story.Painting.Medium.self] }
            set { self[Story.Painting.Medium.self] = newValue }
        }

        /// Whether the painting of a place is set down at once: true inside an undrawn place's making.
        var setDown: Bool {
            get { self[Story.Painting.Down.self] }
            set { self[Story.Painting.Down.self] = newValue }
        }
    }
#endif
