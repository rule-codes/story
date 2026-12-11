public import Rational

public enum Story {}

extension Story {
    public static func seconds(_ instant: Rational) -> Double {
        instant.approximation(as: Double.self)
    }

    public static func instant(_ seconds: Double) -> Rational {
        do throws(Rational.Error) {
            return try Rational(exactly: seconds).rounded(denominator: 1000)
        } catch {
            preconditionFailure("\(seconds) s is not a time")
        }
    }

    static func fraction(_ numerator: Int, _ denominator: Int) -> Rational {
        do throws(Rational.Error) {
            return try Rational(numerator: numerator, denominator: denominator)
        } catch {
            preconditionFailure("a span over \(denominator)")
        }
    }
}
