internal import Cardinal
internal import Unicode_UCD

extension Unicode.Scalar {

    internal func presentsEmoji(after previous: Unicode.Scalar) -> Bool {
        switch value {
        case 0xFE0F: previous.properties.isEmoji
        case 0x1F3FB...0x1F3FF: previous.properties.isEmojiModifierBase
        default: previous.value == 0x200D && properties.isEmoji
        }
    }

    internal func columns(ambiguous: Console.Ambiguous) -> Cardinal {
        switch value {
        case 0x20...0x7E, 0xAD: return .one
        default: break
        }
        switch properties.generalCategory {
        case .control, .lineSeparator, .paragraphSeparator, .nonspacingMark, .enclosingMark: return .zero
        case .format where properties.isDefaultIgnorableCodePoint: return .zero
        default: break
        }
        switch Unicode.UCD.Hangul(self) {
        case .vowel, .trailing: return .zero
        default: break
        }
        return switch Unicode.UCD.Width(self) {
        case .fullwidth, .wide: Cardinal(2)
        case .ambiguous: ambiguous == .wide ? Cardinal(2) : .one
        case .neutral, .halfwidth, .narrow: .one
        }
    }
}
