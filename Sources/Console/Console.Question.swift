#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS) || os(Linux)

    import Byte
    import Kernel
    import Kernel_Terminal
    public import Terminal

    extension Console {

        public struct Question: Hashable, Sendable {

            public let input: Terminal.Stream

            public let output: Terminal.Stream

            public init(input: Terminal.Stream = .stdin, output: Terminal.Stream = .stdout) {
                self.input = input
                self.output = output
            }
        }
    }

    extension Console.Question {

        public func text(_ prompt: Swift.String) throws(Error) -> Swift.String {
            try write("\(prompt) ")
            return try reply()
        }

        public func hidden(_ prompt: Swift.String) throws(Error) -> Swift.String {
            try write("\(prompt) ")
            guard input.interactive() else {
                return try reply()
            }
            let typed: Swift.String
            do throws(Error) {
                typed = try concealed()
            } catch {
                try write("\n")
                throw error
            }
            try write("\n")
            return typed
        }

        public func confirmation(
            _ prompt: Swift.String,
            default fallback: Answer? = nil
        ) throws(Error) -> Answer {
            let choices =
                switch fallback {
                case .yes: "[Y/n]"
                case .no: "[y/N]"
                case nil: "[y/n]"
                }
            while true {
                let reply = try text("\(prompt) \(choices)")
                if reply.isEmpty, let fallback {
                    return fallback
                }
                if let answer = Answer(reply: reply) {
                    return answer
                }
            }
        }

        public func choice<Option>(
            _ prompt: Swift.String,
            of options: [Option],
            label: (Option) -> Swift.String
        ) throws(Error) -> Option {
            guard !options.isEmpty else {
                throw .empty
            }
            var list = "\(prompt)\n"
            for (number, option) in zip(1..., options) {
                list += "\(number)) \(label(option))\n"
            }
            try write(list)
            while true {
                let reply = try text(">")
                if let number = Swift.Int(reply), number > 0, let option = options.dropFirst(number - 1).first {
                    return option
                }
            }
        }
    }

    extension Console.Question {

        private func write(_ string: Swift.String) throws(Error) {
            if output == .stdout {
                Console.Output.flush()
            }
            do throws(Kernel.IO.Write.Error) {
                try output.write(string.utf8.map(Byte.init(bitPattern:)))
            } catch {
                throw .input(.write(error))
            }
        }

        private func reply() throws(Error) -> Swift.String {
            var bytes: [Swift.UInt8] = []
            var isEnded = false
            while true {
                guard let byte = try next() else {
                    isEnded = true
                    break
                }
                if byte == Swift.UInt8(ascii: "\n") {
                    break
                }
                bytes.append(byte)
            }
            if !input.interactive() {
                try write("\n")
            }
            if isEnded, bytes.isEmpty {
                throw .ended
            }
            if bytes.last == Swift.UInt8(ascii: "\r") {
                bytes.removeLast()
            }
            return Swift.String(decoding: bytes, as: Swift.UTF8.self)
        }

        private func next() throws(Error) -> Swift.UInt8? {
            var byte: Swift.UInt8 = 0
            do throws(Kernel.IO.Read.Error) {
                let count = try Swift.withUnsafeMutableBytes(of: &byte) { buffer throws(Kernel.IO.Read.Error) -> Swift.Int in
                    Swift.Int(bitPattern: try unsafe input.read(into: buffer))
                }
                return count > 0 ? byte : nil
            } catch {
                throw .input(.read(error))
            }
        }

        private func concealed() throws(Error) -> Swift.String {
            var reader: Console.Input.Reader
            do throws(Console.Input.Error) {
                reader = try Console.Input.Reader.start(
                    stream: input,
                    capacity: 1,
                    configuration: Console.Input.Configuration(mouse: false, paste: false, kitty: false)
                )
            } catch {
                throw .input(error)
            }
            let outcome: Swift.Result<Swift.String, Console.Question.Error>
            do throws(Error) {
                outcome = .success(try entry(from: &reader))
            } catch {
                outcome = .failure(error)
            }
            do throws(Console.Input.Error) {
                try reader.stop()
            } catch {
                throw .input(error)
            }
            return try outcome.get()
        }

        private func entry(from reader: inout Console.Input.Reader) throws(Error) -> Swift.String {
            var entry = Entry()
            while true {
                let event: Terminal.Input.Event?
                do throws(Console.Input.Error) {
                    event = try reader.nextEvent()
                } catch Console.Input.Error.parser {
                    reader.parseBuffer.removeAll()
                    continue
                } catch {
                    throw .input(error)
                }
                guard let event else {
                    throw .ended
                }
                switch entry.apply(event) {
                case .more: continue
                case .complete: return entry.text
                case .cancelled: throw .cancelled
                case .ended: throw .ended
                }
            }
        }
    }

#endif
