import Console_Shims
import ISO_9899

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
        text.withCString { pointer in
            _ = unsafe ISO.`9899`.Stdio.put(pointer, to: .error)
        }
    }
}
