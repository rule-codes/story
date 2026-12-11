#if Watercolor
    import Dependency
    public import Easing
    public import Rational
    public import Story
    public import Watercolor

    extension Story.Painting {

        public struct Stage {
            let stage: Story.Stage
            let trace: Watercolor.Trace?
        }
    }

    extension Watercolor.Sheet {

        public var stage: Story.Painting.Stage {
            @Dependency(\.stage) var stage
            return Story.Painting.Stage(stage: stage, trace: asking)
        }
    }

    extension Story.Painting.Stage {

        public var seconds: Double? {
            trace?.note(Asked.clock(stage.clock))
            return stage.clock.seconds
        }

        public var instant: Rational? {
            trace?.note(Asked.clock(stage.clock))
            return stage.clock.instant
        }

        public var isLive: Bool {
            trace?.note(Asked.live(stage.isLive))
            return stage.isLive
        }

        public func eased(_ easing: Easing<Double>, from start: Rational, over span: Rational) -> Double {
            let answer = stage.eased(easing, from: start, over: span)
            trace?.note(Asked.eased(easing, from: start, over: span, answer: answer))
            return answer
        }

        public var whole: Story.Stage {
            trace?.note(Asked.whole(stage))
            return stage
        }
    }
#endif
