#if Sound
    import Story
    import Story_Sound
    import Ordinal
    import Rational
    import Sound
    import Testing

    @Suite
    struct `Cue Tests` {
        static let motifs: [`Schedule Tests`.Theme: Story.Motif] = [
            .box: Story.Motif(.restarts(from: 0), duration: 60, gain: 1.6),
            .piano: Story.Motif(.anchored(40, on: "two again"), duration: 120),
        ]

        @Test
        func `an anchored theme reaches its anchor on the named beat`() {
            let schedule = `Schedule Tests`.schedule
            let piano = schedule.cues(Self.motifs).filter { $0.source == .piano }
            let start = schedule.beats.layers[2].lifetime.lowerBound
            let cue = piano.first { $0.at <= start && start < $0.at + $0.length }
            #expect(cue.map { $0.from + (start - $0.at) } == 40)
        }

        @Test
        func `two themes never sound together and every cue lies inside its track and the film`() {
            let schedule = `Schedule Tests`.schedule
            let cues = schedule.cues(Self.motifs)
            for a in cues where a.source == .box {
                for b in cues where b.source == .piano {
                    #expect(a.at + a.length <= b.at || b.at + b.length <= a.at)
                }
            }
            for cue in cues {
                #expect(cue.from >= 0)
                let motifDuration = Self.motifs[cue.source]?.duration ?? 0
                #expect(cue.from + cue.length <= motifDuration)
                #expect(cue.at >= 0 && cue.at + cue.length <= schedule.beats.span?.upperBound ?? 0)
            }
        }

        @Test
        func `a quieter mood plays the theme softer`() {
            let cues = `Schedule Tests`.schedule.cues(Self.motifs).filter { $0.source == .piano }
            #expect(cues.count == 2)
            #expect(cues[0].gain < cues[1].gain)
        }
    }
#endif
