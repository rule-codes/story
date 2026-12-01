#if Sound
    public import Story
    public import ITU_R_BS_1770_Signal
    public import Signal

    extension Story.Schedule {

        /// Failures raised while mixing a scheduled story's music bed and narration take.
        public enum Error: Swift.Error {
            case signal(Signal<Float>.Error)
            case loudness(ITU.R.BS.`1770`.Error)
            case missing(Theme)
        }
    }
#endif
