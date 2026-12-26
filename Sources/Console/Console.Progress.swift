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
        let cells = Swift.Int(clamping: width)
        let filled = Swift.Int(share(of: Swift.UInt(cells)))
        let bar = Swift.String(repeating: "=", count: filled) + Swift.String(repeating: " ", count: cells - filled)
        return "\(title) [\(bar)] \(share(of: 100))%"
    }

    private func share(of whole: Swift.UInt) -> Swift.UInt {
        let total = Swift.UInt(Swift.Int(clamping: self.total))
        guard total > 0 else { return whole }
        let product = Swift.UInt(Swift.Int(clamping: completed)).multipliedFullWidth(by: whole)
        return total.dividingFullWidth(product).quotient
    }
}
