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

    extension Story.Schedule.Error {
        static func signal<Result>(_ make: () throws(Signal<Float>.Error) -> Result) throws(Self) -> Result {
            do throws(Signal<Float>.Error) {
                return try make()
            } catch {
                throw .signal(error)
            }
        }

        static func loudness<Result>(_ make: () throws(ITU.R.BS.`1770`.Error) -> Result) throws(Self) -> Result {
            do throws(ITU.R.BS.`1770`.Error) {
                return try make()
            } catch {
                throw .loudness(error)
            }
        }
    }

    extension Story.Schedule.Error: Swift.Equatable {}
    extension Story.Schedule.Error: Swift.Hashable {}
#endif
