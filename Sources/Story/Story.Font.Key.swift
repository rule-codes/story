public import Dependency
public import ISO_14496_22

extension Story.Font {

    public enum Key {}
}

extension Story.Font.Key: Dependency::Dependency<Never>.Key {
    public static var liveValue: ISO.`14496`.`22`.FontFile? { nil }
}
