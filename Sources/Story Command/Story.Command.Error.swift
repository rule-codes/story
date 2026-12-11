#if Command
    public import File_System
    public import Story
    public import Path
    public import Transcript
    public import Transcript_Heard
    public import Typesetting
    public import Typesetting_File

    extension Story.Command {
        public enum Error: Swift.Error {
            case path(Path.Error)
            case read(File.System.Read.Full.Error)
            case face(Typesetting.File.Error)
            case transcript(Transcript.Heard.Error)
            case heard
            case language(Swift.String, spoken: [Swift.String])
            case timing(Story.Read.Error)
            case setting(Swift.String)
            case tempo
            case decoding(Path)
            case hearing(any Swift.Error)
            case sound(any Swift.Error)
            case write(File.System.Write.Atomic.Error)
        }
    }

    extension Story.Command.Error {
        static func sounding(_ error: any Swift.Error) -> Self {
            (error as? Self) ?? .sound(error)
        }

        var reason: any Swift.Error {
            switch self {
            case .sound(let reason), .hearing(let reason): reason
            default: self
            }
        }
    }
#endif
