public import Cardinal

extension Swift.Character {

    public func columns(ambiguous: Console.Ambiguous = .narrow) -> Cardinal {
        var columns = Cardinal.zero
        var previous: Unicode.Scalar?
        for scalar in unicodeScalars {
            if let previous, scalar.presentsEmoji(after: previous) { return Cardinal(2) }
            columns = columns.add.saturating(scalar.columns(ambiguous: ambiguous))
            previous = scalar
        }
        return columns
    }
}
