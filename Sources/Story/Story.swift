package import Dependency
public import Rational

public enum Story {}

extension Story {
    public static func seconds(_ instant: Rational) -> Double {
        instant.approximation(as: Double.self)
    }

    public static func instant(_ seconds: Double) throws(Rational.Error) -> Rational {
        try Rational(exactly: seconds).rounded(denominator: 1000)
    }
}

extension Story {
    package static func drawn(
        with change: (inout __Dependency.Values) -> Void,
        drawing draw: () throws(Typesetting.Error) -> Picture
    ) throws(Typesetting.Error) -> Picture {
        let drawn = withDependencies(change) {
            Result { () throws(Typesetting.Error) -> Picture in try draw() }
        }
        switch drawn {
        case .success(let picture): return picture
        case .failure(let error): throw error
        }
    }
}
