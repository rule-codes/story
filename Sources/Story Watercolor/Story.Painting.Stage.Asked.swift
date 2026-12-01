#if Watercolor
    import Dependencies
    import Easing
    import Rational
    import Story
    public import Watercolor

    extension Story.Painting.Stage {

        /// What a painting asked of the stage, with the answer it got.
        enum Asked: Watercolor.Question {
            case clock(Story.Stage.Clock)
            case live(Bool)
            case eased(Easing<Double>, from: Rational, over: Rational, answer: Double)
            case whole(Story.Stage)
        }
    }

    extension Story.Painting.Stage.Asked {
        var holds: Bool {
            @Dependency(\.stage) var stage
            switch self {
            case .clock(let clock): return stage.clock == clock
            case .live(let live): return stage.isLive == live
            case .eased(let easing, let start, let span, let answer): return stage.eased(easing, from: start, over: span) == answer
            case .whole(let whole): return stage == whole
            }
        }
    }
#endif
