#if Sound
    public import Story
    public import ITU_R_BS_1770_Signal
    public import Signal

    extension Story.Schedule {

        public enum Error: Swift.Error {
            case signal(Signal<Float>.Error)
            case loudness(ITU.R.BS.`1770`.Error)
            case missing(Theme)
        }
    }

    extension Story.Schedule.Error: Swift.Equatable {}
    extension Story.Schedule.Error: Swift.Hashable {}
#endif
