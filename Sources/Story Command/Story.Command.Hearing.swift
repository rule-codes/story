#if Command
    public import IETF_RFC_5646
    public import Signal
    public import Story
    public import Transcript

    extension Story.Command {
        public struct Hearing: Sendable {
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
