public import Cardinal

extension Console {

    public struct Progress: Hashable, Sendable {

        public let title: Swift.String

        public let total: Cardinal

        public private(set) var completed: Cardinal

        public init(_ title: Swift.String, total: Cardinal) {
            self.title = title
            self.total = total
            self.completed = .zero
        }
    }
}

extension Console.Progress {

    public mutating func advance(to completed: Cardinal) {
        self.completed = Swift.min(completed, total)
    }

    public func line(width: Cardinal = 25) -> Swift.String {
        let filled = Cardinal(share(of: Swift.UInt(width)))
        let empty = width.subtract.saturating(filled)
        let bar =
            Swift.String(repeating: "=", columns: filled)
            + Swift.String(repeating: " ", columns: empty)
        return "\(title) [\(bar)] \(share(of: 100))%"
    }

    private func share(of whole: Swift.UInt) -> Swift.UInt {
        let total = Swift.UInt(self.total)
        guard total > 0 else { return whole }
        let product = Swift.UInt(completed).multipliedFullWidth(by: whole)
        return total.dividingFullWidth(product).quotient
    }
}
