#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS) || os(Linux)

    import Byte
    import Cardinal
    import ECMA_48
    public import Kernel
    import Kernel_Terminal
    public import Terminal
    import Terminal_Error

    extension Console {

        public struct Status: Sendable, Hashable {

            public let output: Terminal.Stream

            public init(output: Terminal.Stream = .stdout) {
                self.output = output
            }
        }
    }

    extension Console.Status {

        public func begin(_ title: Swift.String) throws(Kernel.IO.Write.Error) {
            guard !output.interactive() else { return }
            try write("\(title) [...]\n")
        }

        public func update(_ line: Swift.String) throws(Kernel.IO.Write.Error) {
            guard let columns = columns() else { return }
            try write("\r\(fitted(line, in: columns))\(ECMA.`48`.Screen.eraseLine(.toEnd))")
        }

        public func finish(_ title: Swift.String, as outcome: Outcome) throws(Kernel.IO.Write.Error) {
            let capability = Console.Capability.detect(stream: output)
            let mark =
                switch outcome {
                case .success: Console.Style.success.apply(to: "[Done]", capability: capability)
                case .failure: Console.Style.error.apply(to: "[Failed]", capability: capability)
                }
            guard output.interactive() else {
                return try write("\(title) \(mark)\n")
            }
            try write("\r\(title) \(mark)\(ECMA.`48`.Screen.eraseLine(.toEnd))\n")
        }
    }

    extension Console.Status {

        private func columns() -> Swift.UInt16? {
            do throws(Terminal.Error) {
                return try Terminal.Size.query(stream: output).columns
            } catch {
                return nil
            }
        }

        private func fitted(_ line: Swift.String, in columns: Swift.UInt16) -> Swift.String {
            guard columns > 1 else { return line }
            return Swift.String(line.prefix(columns: Cardinal(Swift.UInt(columns - 1))))
        }

        private func write(_ string: Swift.String) throws(Kernel.IO.Write.Error) {
            if output == .stdout {
                Console.Output.flush()
            }
            try output.write(string.utf8.map(Byte.init(bitPattern:)))
        }
    }

#endif
