public import Cardinal

extension Swift.StringProtocol {

    public func columns(ambiguous: Console.Ambiguous = .narrow) -> Cardinal {
        reduce(into: .zero) { $0 += $1.columns(ambiguous: ambiguous) }
    }

    public func prefix(columns limit: Cardinal, ambiguous: Console.Ambiguous = .narrow) -> SubSequence {
        var used = Cardinal.zero
        return prefix { character in
            used += character.columns(ambiguous: ambiguous)
            return used <= limit
        }
    }

    public func padded(columns count: Cardinal, ambiguous: Console.Ambiguous = .narrow) -> Swift.String {
        var padded = Swift.String(self)
        var used = columns(ambiguous: ambiguous)
        while used < count {
            padded.append(" ")
            used += .one
        }
        return padded
    }
}
