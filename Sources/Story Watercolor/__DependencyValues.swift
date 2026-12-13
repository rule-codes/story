#if Watercolor
    import Story
    public import Dependency
    public import Watercolor

    extension __Dependency.Values {

        public var medium: Watercolor.Medium {
            get { self[Story.Painting.Medium.self] }
            set { self[Story.Painting.Medium.self] = newValue }
        }

        var setDown: Bool {
            get { self[Story.Painting.Down.self] }
            set { self[Story.Painting.Down.self] = newValue }
        }
    }
#endif
