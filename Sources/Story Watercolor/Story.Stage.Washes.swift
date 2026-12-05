#if Watercolor
    public import Story

    extension Story.Stage {

        /// What becomes of a layer's washes as its passage leaves.
        public enum Washes: Sendable, Hashable {
            /// Kept: the layer stays, as a figure the tale keeps its eye on does. Its washes neither drain nor sink,
            /// and where the passage was held they are there from its first frame.
            case kept
            /// Released: the layer's washes drain and sink with the rest of the passage.
            case released
        }
    }
#endif
