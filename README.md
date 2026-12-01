# story

Use this package when a film is told: a voice reads it line by line over music, and each stretch of the reading has its own picture. Write the film as a `Story`, a short list of beats, each naming the words it says (a key into the words, and which of their lines), what is on screen (a `Scene` of your own type), its theme (a `Theme` of your own type, or none) and its mood. `Story.Schedule(_:words:voice:)` lays the beats on the music's clock, a `Tempo` of swift-tempo, and the recorded lines onto its beats, as a swift-timeline `Timeline.Stack` of exact instants; `cut(_:over:face:subtitles:at:)` makes the swift-film `Film.Cut` at a `Motion.Format`, the words set as swift-titling `Titling.Subtitle`s under each line as it is heard, and asks each beat's place for each frame's picture from its `Stage`. `cues(_:)` says where each theme plays, and `Story Sound` mixes the themes and the voice into one sound. `Story Watercolor` paints a beat in swift-watercolor, running in wet and sinking back into the paper as the beat begins and ends.

This is not `Storyboard` of swift-motion, which sketches a film as cards before any of it is drawn: a story is the film itself, drawn for real by your scenes, its timing taken from the music and the voice.

## Places and a declared film

A film told in places is a declaration in which film, act, beat, place, layer and prop each have one body. Nothing is observed: a frame is a pure function of the place and the frame's inputs, and a body reads those inputs from the dependencies in scope (swift-dependencies' `@Dependency`, over keys declared with swift-dependency): `\.stage`, `\.format`, `\.moment`, `\.transition`, and under `Story Watercolor` `\.camera` and `\.medium`. The renderer binds them per frame around drawing, so a place made once in a script sees each frame's values, on whatever thread the frame is drawn.

    struct Tale: Story.Film {
        enum Theme { case emperor }
        var tempo: Tempo { Tempo.minute(100) }
        var words: Story.Words { ... }
        var body: some Story.Script<Theme> {
            Story.Act("one") {
                Story.Beat("title", in: Dressing(), opening: .wide) {
                    Story.Line(.enters, .near)
                    Story.Line(.admires, .close)
                }
                .theme(.emperor)
                .hold(.half)
            }
        }
    }

    struct Dressing: Watercolor.Place {
        enum Turn { case enters, admires }
        @Dependency(\.moment) var moment
        var body: Watercolor.Scene {
            let admiring = moment.eased(.settle, after: Turn.admires, over: 0.8)
            Watercolor.Group {
                Watercolor.Layer(depth: 0.3) { Wall() }.wet(wash).pen(0.9)
                Watercolor.Layer(depth: 1) { Emperor(admiring: admiring) }
            }
            .seed(401)
            .camera(rig) { framing in ... }
        }
    }

- A `Story.Place` names its `Turn`s and draws the frame in scope; `Watercolor.Place` requires only `Turn` and `body`. A `Story.Moment` is one type for every place: a place asks for its own turns by value, `moment.at(Turn.enters)`, and a turn of another place is never found.
- A `Story.Line` is one line of a beat's words as the picture answers it: the turn that happens on it and the framing the camera takes for it. A turn is at the first line of its passage that carries it; a framing is taken 0.15 s before its line. A `Story.Framing` is a named zoom on the subject its place gives it, `held`, or `on` a point at a zoom of the script's own.
- The atoms compose, and the fluent forms are sugar over them. `Watercolor.Layer(depth:)` is only a plane of the camera. When the pen starts is a `Watercolor.Pen.Entry` and running in wet a `Watercolor.Wet.Wash` (drops, seed, sink); `.pen(_:)` and `.wet(_:)` apply them to any painting, a single prop inside a layer included. A layer run in wet soaks in its own plane, so its drops are in the painting's coordinates.
- A body's modifiers set up its sheet and camera: `.seed(_:)`, `.camera(_:subject:)`, `.shots(_:)`, `.drawn(with:)`, `.vignette(_:)`; the later one wins, and what none sets falls to the format.
- A whole place is wrapped the same way: `titled(_:ink:)` lays a `Story.Title` over it in an ink of the house's, and `undrawn()` sets it down at once, never drawn in by the pen, its making still the place's own, so what a house binds to its making (its paper and ink) holds.
- A `Story.Film` is a swift-film `Film.Protocol`: it has a format, a tempo, words (and translations) and a body of acts; `screenplay`, `keys`, `schedule(_:)` and `cut(_:over:face:subtitles:)` follow, and `subtitles(_:)` says where its lines are set and how it takes the house's subtitle style. `theme`, `mood`, `hold`, `continued`, `resting`, `saying` and `named` set the rest of a beat.
- `Story.Schedule(_:starts:lines:end:)` lays a script where its maker says, for a film that follows a recording as read; nothing is moved onto the tempo and no words are set.
- `Story.Transition` is how a passage comes onto the frame and leaves it: `page` is the brisk turn, `calm` a short slow travel with an early fade. `Story.Stage.walk` and `sway` are the clock's two small motions. `Story.Camera.Rig.window(_:)` holds every shot's subject at the middle of the frame, for a painting larger than its frame.
- `Story.Schedule.cut(_:over:face:subtitles:at:)` is the film of such a story at a `Motion.Format` over its ground, `proofs(rate:every:)` its beats' proof sheets, and `length` the end of its last beat. `Story.Proof.sheet(_:on:over:face:ink:)` lays proofs of places on one sheet, each a frame with its name under it, as a house's gallery prints them. `Story Command` (trait `Command`) gives a told film its command line through swift-film's: `main(over:face:subtitles:sound:)` takes the film's ground, its face by its place in the fonts' folder, and the house's subtitle style for a face and a format.

## Laws

- The clock is the music's: a `Tempo`'s beat is its `period` and its bar its meter's beats. A schedule, a voice and a read count in exact `Rational` seconds, the beats and each beat's lines laid on `Timeline.Stack`s; so do a stage and a moment, which places evaluate their easings on. A decimal written by hand is exactly that decimal (`1.6` is 8/5). An easing is evaluated at the exact difference between the clock and its start, made a `Double` only then; `Stage.Clock.seconds` and `Story.seconds(_:)` are the approximate views for drawing, and `Story.instant(_:)` reads a computed `Double` to the millisecond. A turn a passage lacks has no instant: `moment.at(_:)` is `nil`. Every story beat starts on a beat of the tempo, lasts a whole number of them, and the first word of every line that follows a pause lands on one: the first beat of the tempo at or after the end of the line before it and a gap (or the beat's start and a lead), less a tolerance. A line said straight after the one before it in the recording, within `joined` seconds, keeps its place in the recording, so the voice is cut only where its speaker paused. A beat ends on the first beat of the meter a tail after its last line, and `hold` bars later.
- The voice is a `Story.Voice`: for each words key, each line's span in the recording. `Voice(_:heard:)` takes them from a swift-transcript `Transcript` of the recording by aligning the words to it (`Transcript.Alignment`), a line spanning its first heard word to its last. A line that was not heard is the beat's `card`: words shown, not said. `Voice(estimating:)` paces lines at a fixed rate where there is no recording.
- Words are one language's text by key, in the order it is said (`Story.Words(.nl, [...])`, the language an RFC 5646 tag), with lines between `|`; `/` and `//` are pauses in the reading and are never shown. `{name}` is a mark: after a word, that word's end; before one, its start; standing alone after a paragraph's last word, the paragraph's end (`Story.Anchor.end(_:)`). A film's `words` are its first language and `translations` the rest.
- A film that follows its read names moments of it by mark (`.at(.mark("tree"))`, `Story.Line(.sits, at: .mark("sat"))`): a `Story.Read` laid with the film's words resolves each to the word it is on, its keys in order being the read's paragraphs, so one script is laid on the read of any language whose words carry the same marks. A mark named twice is refused, and one the read does not have is `missing`.
- Beats marked `continues` are one passage with the beat before: one picture, its `Stage` counted from the passage's first beat, lasting the passage, with the lines of all its beats. A beat that `rests` holds its last frame: its stage never ends.
- A beat's lines are one `Titling.Subtitle`: each line's words come in one after another from 0.12 s before it is heard, 35 ms apart, over 0.4 s, and leave 0.3 s after it or as the next line comes in, at least 0.2 s after they came; the last line of a beat that rests stays. The house's band lies under them whenever the beat has words.
- A stage's `ink` and `words` fade in its last second; `shift` and `placed` carry the painting in from the right as a passage begins and out to the left as it ends.
- A theme is a `Story.Motif` of a recording: one entering where a beat with it follows a beat with another theme starts 0.7 s after that beat begins; one leaving falls over 1.6 s, ending 0.6 s after its last beat, so two themes never sound together. A motif `restarts` from a point of its recording at every entry, or is `anchored` so that a point of its recording falls on the start of a named beat, whatever comes before. Its gain is the motif's `gain` times the beat's mood's `gain`, each a swift-signal `Signal<Float>.Gain`: bright 1, warm 0.8, quiet 0.55, dark 0.1, which is near silence; a change of mood inside a theme crossfades over 0.4 s at the beat's start. A motif's entry points and its recording's length are exact seconds, and `cues(_:)` keeps every instant exact as `Sound.Cue`'s `Rational`s; they become ticks only where swift-sound lays the cues. A cue never runs outside its recording.
- `Story.Turn` is a change of value at an instant, over a span and an easing, held before and after; a list of them is a swift-timeline `Timeline.Track`.
- `Story.Camera` frames a picture painted at depths: a plane at depth d is pushed by `closer × d × push` about the focus and drifted, then zoomed toward its subject, which `Shot`s move by gliding from one framing to the next.
- `Story Sound` (trait `Sound`) mixes the cues and the voice as `Signal`s of swift-signal through its `Signal.Mix`, with the loudness steps of swift-itu-r-bs-1770's `ITU-R BS 1770 Signal`: the music set some LU under the voice's loudness (`under`), ducked under every word (`ducking`), the voice brought to `speech` below `peak` and the whole to `loudness` below `ceiling`, the voice laid line by line as `Sound.Cue`s where the schedule says, each piece cut from a little before its first word to a little after its last.
