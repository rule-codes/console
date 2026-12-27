internal import Cardinal

extension Swift.String {

    internal init(repeating text: Swift.String, columns: Cardinal) {
        self.init(repeating: text, count: Swift.max(0, Swift.Int(clamping: columns)))
    }
}
