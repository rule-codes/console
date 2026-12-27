public import Cardinal

extension Swift.StringProtocol {

    public func columns(ambiguous: Console.Ambiguous = .narrow) -> Cardinal {
        reduce(into: .zero) { $0 = $0.add.saturating($1.columns(ambiguous: ambiguous)) }
    }

    public func prefix(columns limit: Cardinal, ambiguous: Console.Ambiguous = .narrow) -> SubSequence {
        var used = Cardinal.zero
        return prefix { character in
            used = used.add.saturating(character.columns(ambiguous: ambiguous))
            return used <= limit
        }
    }

    public func padded(columns count: Cardinal, ambiguous: Console.Ambiguous = .narrow) -> Swift.String {
        var padded = Swift.String(self)
        var used = columns(ambiguous: ambiguous)
        while used < count {
            padded.append(" ")
            used = used.add.saturating(.one)
        }
        return padded
    }
}

extension Swift.StringProtocol {

    public func wrapped(
        columns: Cardinal,
        after used: Cardinal = .zero,
        indent: Cardinal = .zero,
        ambiguous: Console.Ambiguous = .narrow
    ) -> [Swift.String] {
        let width = Swift.Int(clamping: columns)
        var filled = Swift.Int(clamping: used)
        if filled + Swift.Int(clamping: self.columns(ambiguous: ambiguous)) <= width {
            return [Swift.String(self)]
        }
        let hanging = Swift.Int(clamping: indent)
        var lines: [Swift.String] = []
        var line = ""
        var isStarted = false
        for unit in Console.Wrapping.Unit.units(of: Swift.Substring(self), ambiguous: ambiguous) {
            let size = Swift.Int(clamping: unit.text.columns(ambiguous: ambiguous))
            let gap = Swift.Int(clamping: unit.gap.columns(ambiguous: ambiguous)) + unit.gap.count { $0 == "\t" }
            let isBehind = !isStarted && used > .zero
            if filled + gap + size > width, isStarted || isBehind {
                lines.append(line)
                filled = Swift.max(0, Swift.min(hanging, width - size))
                line = Swift.String(repeating: " ", count: filled)
            } else if isStarted || filled + gap + size <= width {
                line += unit.gap
                filled += gap
            } else {
                filled = Swift.max(0, width - size)
                line = Swift.String(repeating: " ", count: filled)
            }
            line += unit.text
            filled += size
            isStarted = true
        }
        lines.append(line)
        return lines
    }
}
