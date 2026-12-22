// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "story",
    platforms: [.macOS(.v27), .iOS(.v27), .tvOS(.v27), .watchOS(.v27), .visionOS(.v27)],
    products: [
        .library(name: "Story", targets: ["Story"]),
        .library(name: "Story Watercolor", targets: ["Story Watercolor"]),
        .library(name: "Story Sound", targets: ["Story Sound"]),
        .library(name: "Story Command", targets: ["Story Command"]),
        .library(name: "Story Transcript Dictation", targets: ["Story Transcript Dictation"]),
    ],
    traits: [
        .trait(name: "Watercolor", description: "Story Watercolor: a beat painted in swift-watercolor, running in wet and sinking back into the paper"),
        .trait(name: "Sound", description: "Story Sound: the story's themes and its voice mixed as one sound with swift-sound"),
        .trait(
            name: "Command",
            description: "Story Command: a told film drawn and mixed from the command line through swift-film's",
            enabledTraits: ["Sound"]
        ),
        .trait(
            name: "TranscriptDictation",
            description: "Story Transcript Dictation: a recorded voice heard by the device's dictation with swift-transcript-dictation, for a film's command",
            enabledTraits: ["Command"]
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/cardinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/dependency", branch: "main"),
        .package(url: "https://github.com/rule-codes/easing", branch: "main"),
        .package(url: "https://github.com/rule-codes/numeric", branch: "main"),
        .package(url: "https://github.com/rule-codes/ordinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/rate", branch: "main"),
        .package(url: "https://github.com/rule-codes/rational", branch: "main"),
        .package(url: "https://github.com/rule-codes/tempo", branch: "main"),
        .package(url: "https://github.com/rule-codes/threefry", branch: "main"),
        .package(url: "https://github.com/rule-codes/vector", branch: "main"),
        .package(url: "https://github.com/rule-codes/motion", branch: "main", traits: ["Encoding", "FileSystem", "Picture", "Timeline"]),
        .package(url: "https://github.com/rule-codes/film", branch: "main", traits: ["Command"]),
        .package(url: "https://github.com/rule-codes/titling", branch: "main"),
        .package(url: "https://github.com/rule-codes/picture", branch: "main", traits: ["CPU", "Coder", "Drawing", "Metal", "PNG", "FileCache"]),
        .package(url: "https://github.com/rule-codes/watercolor", branch: "main"),
        .package(url: "https://github.com/rule-codes/sound", branch: "main", traits: ["File", "Path"]),
        .package(url: "https://github.com/rule-codes/file-system", branch: "main"),
        .package(url: "https://github.com/rule-codes/path", branch: "main"),
        .package(url: "https://github.com/rule-codes/itu-r-bs-1770", branch: "main", traits: ["Signal"]),
        .package(url: "https://github.com/rule-codes/transcript", branch: "main"),
        .package(url: "https://github.com/rule-codes/transcript-heard", branch: "main"),
        .package(url: "https://github.com/rule-codes/transcript-dictation", branch: "main", traits: ["Speech"]),
        .package(url: "https://github.com/rule-codes/typesetting", branch: "main", traits: ["File"]),
        .package(url: "https://github.com/rule-codes/iso-14496-22", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-5646", branch: "main"),
        .package(url: "https://github.com/rule-codes/signal", branch: "main"),
        .package(url: "https://github.com/rule-codes/timeline", branch: "main"),
    ],
    targets: [
        .target(
            name: "Story",
            dependencies: [
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Dependency", package: "dependency"),
                .product(name: "Easing", package: "easing"),
                .product(name: "Film", package: "film"),
                .product(name: "ISO 14496-22", package: "iso-14496-22"),
                .product(name: "Motion", package: "motion"),
                .product(name: "Motion Picture", package: "motion"),
                .product(name: "Motion Reel", package: "motion"),
                .product(name: "Numeric", package: "numeric"),
                .product(name: "Ordinal", package: "ordinal"),
                .product(name: "Picture", package: "picture"),
                .product(name: "Rate", package: "rate"),
                .product(name: "Rational", package: "rational"),
                .product(name: "IETF RFC 5646", package: "ietf-rfc-5646"),
                .product(name: "Signal", package: "signal"),
                .product(name: "Tempo", package: "tempo"),
                .product(name: "Threefry", package: "threefry"),
                .product(name: "Timeline", package: "timeline"),
                .product(name: "Titling", package: "titling"),
                .product(name: "Transcript", package: "transcript"),
                .product(name: "Vector", package: "vector"),
            ]
        ),
        .target(
            name: "Story Watercolor",
            dependencies: [
                .target(name: "Story"),
                .product(name: "Dependency", package: "dependency", condition: .when(traits: ["Watercolor"])),
                .product(name: "Easing", package: "easing", condition: .when(traits: ["Watercolor"])),
                .product(name: "Picture Drawing", package: "picture", condition: .when(traits: ["Watercolor"])),
                .product(name: "Picture Dependency", package: "picture", condition: .when(traits: ["Watercolor"])),
                .product(name: "Rate", package: "rate", condition: .when(traits: ["Watercolor"])),
                .product(name: "Rational", package: "rational", condition: .when(traits: ["Watercolor"])),
                .product(name: "Threefry", package: "threefry", condition: .when(traits: ["Watercolor"])),
                .product(name: "Watercolor", package: "watercolor", condition: .when(traits: ["Watercolor"])),
            ]
        ),
        .target(
            name: "Story Sound",
            dependencies: [
                .target(name: "Story"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Ordinal", package: "ordinal"),
                .product(name: "Rate", package: "rate"),
                .product(name: "Rational", package: "rational"),
                .product(name: "Signal", package: "signal"),
                .product(name: "Sound", package: "sound"),
                .product(name: "ITU R BS 1770", package: "itu-r-bs-1770"),
                .product(name: "ITU R BS 1770 Signal", package: "itu-r-bs-1770"),
                .product(name: "Threefry", package: "threefry"),
            ]
        ),
        .target(
            name: "Story Command",
            dependencies: [
                .target(name: "Story"),
                .target(name: "Story Sound"),
                .product(name: "File System", package: "file-system"),
                .product(name: "ISO 14496-22", package: "iso-14496-22"),
                .product(name: "Film", package: "film"),
                .product(name: "Film Command", package: "film"),
                .product(name: "Numeric", package: "numeric"),
                .product(name: "Ordinal", package: "ordinal"),
                .product(name: "Path", package: "path"),
                .product(name: "Rate", package: "rate"),
                .product(name: "Rational", package: "rational"),
                .product(name: "IETF RFC 5646", package: "ietf-rfc-5646"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Signal", package: "signal"),
                .product(name: "Sound", package: "sound"),
                .product(name: "Sound AVFoundation", package: "sound"),
                .product(name: "Picture", package: "picture"),
                .product(name: "Titling", package: "titling"),
                .product(name: "Transcript", package: "transcript"),
                .product(name: "Transcript Heard", package: "transcript-heard"),
                .product(name: "Typesetting", package: "typesetting"),
                .product(name: "Typesetting File", package: "typesetting"),
            ]
        ),
        .target(
            name: "Story Transcript Dictation",
            dependencies: [
                .target(name: "Story"),
                .target(name: "Story Command"),
                .product(name: "Transcript", package: "transcript", condition: .when(traits: ["TranscriptDictation"])),
                .product(name: "Transcript Dictation Speech", package: "transcript-dictation", condition: .when(traits: ["TranscriptDictation"])),
            ]
        ),
        .testTarget(
            name: "Story Tests",
            dependencies: [
                .target(name: "Story"),
                .target(name: "Story Command"),
                .target(name: "Story Sound"),
                .target(name: "Story Watercolor"),
                .product(name: "Dependency", package: "dependency"),
                .product(name: "Easing", package: "easing"),
                .product(name: "Film", package: "film"),
                .product(name: "ISO 14496-22 Test Support", package: "iso-14496-22"),
                .product(name: "ITU R BS 1770", package: "itu-r-bs-1770"),
                .product(name: "ITU R BS 1770 Signal", package: "itu-r-bs-1770"),
                .product(name: "Motion", package: "motion"),
                .product(name: "Motion Reel", package: "motion"),
                .product(name: "Picture Drawing", package: "picture"),
                .product(name: "Picture Dependency", package: "picture"),
                .product(name: "Picture", package: "picture"),
                .product(name: "Watercolor", package: "watercolor"),
                .product(name: "Rate", package: "rate"),
                .product(name: "Ordinal", package: "ordinal"),
                .product(name: "Rational", package: "rational"),
                .product(name: "IETF RFC 5646", package: "ietf-rfc-5646"),
                .product(name: "Signal", package: "signal"),
                .product(name: "Sound", package: "sound"),
                .product(name: "Threefry", package: "threefry"),
                .product(name: "Transcript", package: "transcript"),
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}
