internal import Cardinal

extension Console.Wrapping {

    internal struct Unit {

        internal let gap: Swift.String

        internal var text: Swift.String
    }
}

extension Console.Wrapping.Unit {

    private static var closing: Swift.Set<Swift.Character> {
        ["、", "。", "，", "．", "」", "』", "）", "】", "！", "？", "：", "；", "ー"]
    }

    private static var opening: Swift.Set<Swift.Character> {
        ["「", "『", "（", "【"]
    }

    internal static func units(
        of text: Swift.Substring,
        ambiguous: Console.Ambiguous
    ) -> [Self] {
        var units: [Self] = []
        var gap = ""
        var isAfterNarrow = false
        var isAfterOpening = false
        for character in text {
            if character == " " || character == "\t" {
                gap.append(character)
                isAfterNarrow = false
                isAfterOpening = false
                continue
            }
            let isNarrow = character.columns(ambiguous: ambiguous) <= .one
            if gap.isEmpty,
                isAfterOpening || closing.contains(character) || (isNarrow && isAfterNarrow),
                var last = units.popLast()
            {
                last.text.append(character)
                units.append(last)
            } else {
                units.append(Self(gap: gap, text: Swift.String(character)))
            }
            gap = ""
            isAfterNarrow = isNarrow
            isAfterOpening = opening.contains(character)
        }
        return units
    }
}
