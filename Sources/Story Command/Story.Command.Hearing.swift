#if Command
    public import IETF_RFC_5646
    public import Signal
    public import Story
    public import Transcript

    extension Story.Command {
        /// How a recording is heard: the words spoken in a sound in a language, each with when it was spoken. With
        /// one, a film's command makes the heard file of a take that has none, and a review names the words its
        /// mix loses. `Story Transcript Dictation` gives the device's dictation as one.
        public struct Hearing: Sendable {
            /// The words heard in a sound in a language; a failure is `Story.Command.Error.hearing` with its reason.
            public let heard: @Sendable (Signal<Float>, IETF.RFC.`5646`.Tag) async throws(Story.Command.Error) -> Transcript

            public init<Failure: Swift.Error>(
                _ heard: @escaping @Sendable (Signal<Float>, IETF.RFC.`5646`.Tag) async throws(Failure) -> Transcript
            ) {
                self.heard = { sound, language throws(Story.Command.Error) in
                    do throws(Failure) {
                        return try await heard(sound, language)
                    } catch {
                        throw .hearing(error)
                    }
                }
            }
        }
    }
#endif
