import Tempo

extension Tempo {
    static func minute(_ beats: Integer) -> Self {
        do throws(Rate.Error) {
            return try Self(minute: beats)
        } catch {
            preconditionFailure("The tests state a tempo above zero")
        }
    }
}
