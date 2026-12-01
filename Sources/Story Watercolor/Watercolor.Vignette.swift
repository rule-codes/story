#if Watercolor
    public import Story
    public import Watercolor
    import Threefry

    extension Watercolor.Vignette {

        /// A vignette open almost to the edges of a format.
        public static func open(on format: Motion.Format, seed: UInt64) -> Self {
            Self(
                center: format.point(at: Scale([0.5, 0.5])),
                rx: format.size.width.underlying * 0.47,
                ry: format.size.height.underlying * 0.45,
                seed: Threefry.Key(seed: seed)
            )
        }
    }
#endif
