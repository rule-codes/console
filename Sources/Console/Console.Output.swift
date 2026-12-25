import Console_Shims

extension Console {

    public enum Output {}
}

extension Console.Output {

    public static func flush() {
        _ = console_flush_output()
    }
}

extension Console.Output {

    public static func error(_ text: Swift.String) {
        var text = text
        text.withUTF8 { bytes in
            _ = unsafe console_write_error(bytes.baseAddress, bytes.count)
        }
    }
}
