public import Rational

/// Narrative timing, camera framing, subtitles, voice alignment, and score cues for short films.
public enum Story {}

extension Story {
    /// An instant of a told film in seconds as a `Double`, for an easing, a drawing or a signal to be evaluated at.
    /// A schedule, a read and a voice keep exact instants; this is the one place they become approximate.
    public static func seconds(_ instant: Rational) -> Double {
        instant.approximation(as: Double.self)
    }

    /// Seconds computed as a `Double`, read exactly to the millisecond. A time that is not finite traps.
    public static func instant(_ seconds: Double) -> Rational {
        do throws(Rational.Error) {
            return try Rational(exactly: seconds).rounded(denominator: 1000)
        } catch {
            preconditionFailure("\(seconds) s is not a time")
        }
    }

    /// `numerator / denominator` seconds, exactly: one of the grammar's own spans.
    static func fraction(_ numerator: Int, _ denominator: Int) -> Rational {
        do throws(Rational.Error) {
            return try Rational(numerator: numerator, denominator: denominator)
        } catch {
            preconditionFailure("a span over \(denominator)")
        }
    }
}
