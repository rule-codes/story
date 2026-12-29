# story

Use this package when a film is told: a voice reads it line by line over music, and each stretch of the reading has its own picture.

Class: composition.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €2,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/story", branch: "main")`
- `.product(name: "Story", package: "story")`
- `.product(name: "Story Watercolor", package: "story")`, which needs `traits: ["Watercolor"]` on the `.package` line
- `.product(name: "Story Sound", package: "story")`, which needs `traits: ["Sound"]` on the `.package` line
- `.product(name: "Story Command", package: "story")`, which needs `traits: ["Command"]` on the `.package` line
- `.product(name: "Story Transcript Dictation", package: "story")`, which needs `traits: ["TranscriptDictation"]` on the `.package` line

Module `Async` here has the same name as the one of vapor/core; to use both, write:

`.product(name: "Async", package: "core", moduleAliases: ["Async": "VaporAsync"])`

Module `Either` here has the same name as the one of pointfreeco/swift-prelude; to use both, write:

`.product(name: "Either", package: "swift-prelude", moduleAliases: ["Either": "PointFreeEither"])`

Module `Path` here has the same name as the one of mxcl/path.swift; to use both, write:

`.product(name: "Path", package: "path.swift", moduleAliases: ["Path": "MXPath"])`

Module `Path` here has the same name as the one of mxcl/swift-sh, and no alias is known to build both into one app.

Module `Storage` here has the same name as the one of supabase/supabase-swift; to use both, write:

`.product(name: "Storage", package: "supabase-swift", moduleAliases: ["Storage": "SupabaseStorage"])`

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

Module `XML` here has the same name as the one of apple/swift-mmio, and no alias is known to build both into one app.

## Products

- `Story` (library)
- `Story Watercolor` (library)
- `Story Sound` (library)
- `Story Command` (library)
- `Story Transcript Dictation` (library)

## Traits

- `Watercolor`
- `Sound`
- `Command`
- `TranscriptDictation`

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### Story

- `Story` (enum)
- `Story.Act` (struct)
- `Story.Act.Builder` (enum)
- `Story.Acts` (struct)
- `Story.Acts.Builder` (enum)
- `Story.Anchor` (struct)
- `Story.Beat` (struct)
- `Story.Beat.Builder` (enum)
- `Story.Beat.Continuity` (enum)
- `Story.Beat.Ending` (enum)
- `Story.Camera` (struct)
- `Story.Camera.Key` (enum)
- `Story.Camera.Rig` (struct)
- `Story.Camera.Shot` (struct)
- `Story.Event` (struct)
- `Story.Film` (protocol)
- `Story.Font` (enum)
- `Story.Font.Key` (enum)
- `Story.Framing` (enum)
- `Story.Framing.Cue` (struct)
- `Story.Lie` (struct)
- `Story.Line` (struct)
- `Story.Line.Builder` (enum)
- `Story.Moment` (struct)
- `Story.Moment.Key` (enum)
- `Story.Moment.Turn` (struct)
- `Story.Mood` (enum)
- `Story.Motif` (struct)
- `Story.Motif.Entry` (enum)
- `Story.Place` (protocol)
- `Story.Proof` (struct)
- `Story.Read` (struct)
- `Story.Read.Error` (enum)
- `Story.Scene` (struct)
- `Story.Scene.Line` (struct)
- `Story.Schedule` (struct)
- `Story.Schedule.Line` (struct)
- `Story.Schedule.Timed` (struct)
- `Story.Schedule.Utterance` (struct)
- `Story.Screenplay` (struct)
- `Story.Script` (protocol)
- `Story.Stage` (struct)
- `Story.Stage.Clock` (enum)
- `Story.Stage.Key` (enum)
- `Story.Timing` (enum)
- `Story.Title` (struct)
- `Story.Title.Line` (struct)
- `Story.Title.Showing` (enum)
- `Story.Transition` (struct)
- `Story.Transition.Gather` (enum)
- `Story.Transition.Gather.Arrival` (enum)
- `Story.Transition.Gather.Lettering` (enum)
- `Story.Transition.Gather.Points` (struct)
- `Story.Transition.Gather.Points.Key` (enum)
- `Story.Transition.Gather.Share` (struct)
- `Story.Transition.Key` (enum)
- `Story.Transition.Wash` (enum)
- `Story.Transition.Wash.Last` (class)
- `Story.Transition.Way` (enum)
- `Story.Turn` (struct)
- `Story.Voice` (struct)
- `Story.Walk` (struct)
- `Story.Words` (struct)

### Story_Command

- `Story.Command` (enum)
- `Story.Command.Caching` (enum)
- `Story.Command.Error` (enum)
- `Story.Command.Hearing` (struct)
- `Story.Command.Sounding` (struct)
- `Story.Command.Told` (struct)
- `Story.Film.Played` (typealias)
- `Story.Film.Sounding` (typealias)

### Story_Sound

- `Story.Schedule.Error` (enum)

### Story_Watercolor

- `Story.Painting` (enum)
- `Story.Painting.Layer` (struct)
- `Story.Painting.Place` (protocol)
- `Story.Painting.Scene` (struct)
- `Story.Painting.Scene.Builder` (enum)
- `Story.Painting.Setup` (struct)
- `Story.Painting.Stage` (struct)
- `Story.Painting.Titled` (struct)
- `Story.Painting.Titled.Turn` (typealias)
- `Story.Painting.Undrawn` (struct)
- `Story.Painting.Undrawn.Turn` (typealias)
- `Story.Painting.Washed` (struct)
- `Story.Stage.Washes` (enum)
