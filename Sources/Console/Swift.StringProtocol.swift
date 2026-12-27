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
        guard used.add.saturating(self.columns(ambiguous: ambiguous)) > columns else {
            return [Swift.String(self)]
        }
        var filled = used
        var lines: [Swift.String] = []
        var line = ""
        var isStarted = false
        for unit in Console.Wrapping.Unit.units(of: Swift.Substring(self), ambiguous: ambiguous) {
            let size = unit.text.columns(ambiguous: ambiguous)
            let gap = Cardinal(Swift.UInt(clamping: unit.gap.count))
            let start = filled.add.saturating(gap)
            let room = columns.subtract.saturating(size)
            let isBehind = !isStarted && used > .zero
            if start.add.saturating(size) > columns, isStarted || isBehind {
                lines.append(line)
                filled = Swift.min(indent, room)
                line = Swift.String(repeating: " ", columns: filled)
            } else if isStarted || start.add.saturating(size) <= columns {
                line += unit.gap
                filled = start
            } else {
                filled = room
                line = Swift.String(repeating: " ", columns: filled)
            }
            line += unit.text
            filled = filled.add.saturating(size)
            isStarted = true
        }
        lines.append(line)
        return lines
    }
}
