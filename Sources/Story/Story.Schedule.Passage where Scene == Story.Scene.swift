import Easing
import Rate
import Rational
import Standard_Library_Extensions
import Titling

extension Story.Schedule.Passage where Scene == Story.Scene {

    func moment(at age: Rational?) -> Story.Moment {
        let origin = origin
        var turns: [Story.Moment.Turn] = []
        var framings: [Story.Framing.Cue] = []
        var cut = false
        let beats = beats
        for beat in beats.indices {
            let timed = beats[beat]
            if let opening = timed.content.beat.scene.opening {
                if beat == first {
                    framings.append(Story.Framing.Cue(at: 0, framing: opening))
                } else if beat <= position {
                    framings = [Story.Framing.Cue(at: timed.lifetime.lowerBound - origin, framing: opening)]
                } else {
                    cut = true
                }
            }
            for (line, heard) in zip(timed.content.beat.scene.lines, timed.content.lines.layers) {
                let at = heard.lifetime.lowerBound - origin
                if let turn = line.turn {
                    turns.append(Story.Moment.Turn(turn, at: at))
                }
                if !cut, let framing = line.framing {
                    framings.append(Story.Framing.Cue(at: line.at == nil ? at - Story.Moment.anticipation : at, framing: framing, span: line.span))
                }
            }
        }
        var stage = stage(at: age)
        stage.entry = coming?.content.beat.leaves ?? .drains
        stage.exit = closing.content.beat.leaves
        return Story.Moment(stage: stage, turns: turns, framings: framings, card: shown.content.card)
    }

    func points(over points: Story.Transition.Gather.Points) -> Story.Transition.Gather.Points {
        var points = points
        if let coming = coming?.content.beat.scene.leaving { points.coming = coming }
        if let leaving = closing.content.beat.scene.leaving { points.leaving = leaving }
        return points
    }

    func before(at rate: Rate) -> (passage: Self, age: Rational)? {
        guard !shown.content.beat.continues, let coming, coming.content.beat.leaves == .washes,
            let passage = previous, let age = Story.Schedule<Scene, Theme>.last(of: passage.shown.lifetime, at: rate)
        else { return nil }
        return (passage, age)
    }

    func subtitled(_ subtitle: Titling.Subtitle, at clock: Rational) -> Titling.Subtitle.Moment {
        let start = shown.lifetime.lowerBound
        let rests = shown.content.beat.rests
        let times = Story.Stage.cues(shown.content.lines.layers.map { Story.Spans.from($0.lifetime.lowerBound - start, to: $0.lifetime.upperBound - start) })
        let exit: Story.Transition.Way = last == position ? closing.content.beat.leaves : .drains
        let ink = rests ? 1 : Story.Stage(clock: .at(clock), length: shown.lifetime.upperBound - start, exit: exit).words
        return Titling.Subtitle.Moment(
            subtitle.words.map { word in
                guard let time = times.element(at: word.line) else { return 0 }
                let from = time.from + 0.035 * Rational(word.index)
                let entering = Story.evaluated(Easing<Double>.settle, at: clock, from: from, over: 0.4)
                let leaving = time.until.map { Story.evaluated(Easing<Double>.depart, at: clock, from: $0 - 0.22, over: 0.2) } ?? 0
                return entering * (1 - leaving) * ink
            }
        )
    }
}
