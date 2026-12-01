#if Watercolor
    import Dependencies
    public import Easing
    public import Rational
    public import Story
    public import Watercolor

    extension Story.Painting {

        /// The stage of the frame in scope, as a painting asks it through its sheet. Each question is recorded with
        /// its answer, so that the painting is reused on the frames that answer the same: a painting that asks for
        /// an easing that has ended is settled, one that reads the clock is painted whenever the clock moves.
        public struct Stage {
            let stage: Story.Stage
            let trace: Watercolor.Trace?
        }
    }

    extension Watercolor.Sheet {

        /// The stage of the frame in scope, asked on behalf of the painting being painted.
        public var stage: Story.Painting.Stage {
            @Dependency(\.stage) var stage
            return Story.Painting.Stage(stage: stage, trace: asking)
        }
    }

    extension Story.Painting.Stage {

        /// The clock's seconds, or nil for a still. A painting that reads them is painted whenever they change.
        public var seconds: Double? {
            trace?.note(Asked.clock(stage.clock))
            return stage.clock.seconds
        }

        public var instant: Rational? {
            trace?.note(Asked.clock(stage.clock))
            return stage.clock.instant
        }

        /// Whether the stage is animating in time rather than rendered as a still.
        public var isLive: Bool {
            trace?.note(Asked.live(stage.isLive))
            return stage.isLive
        }

        /// `easing` over `[start, start + span]` at the stage's clock, or 1 for a still.
        public func eased(_ easing: Easing<Double>, from start: Rational, over span: Rational) -> Double {
            let answer = stage.eased(easing, from: start, over: span)
            trace?.note(Asked.eased(easing, from: start, over: span, answer: answer))
            return answer
        }

        /// The whole stage. A painting that takes it is painted whenever anything about the stage changes.
        public var whole: Story.Stage {
            trace?.note(Asked.whole(stage))
            return stage
        }
    }
#endif
