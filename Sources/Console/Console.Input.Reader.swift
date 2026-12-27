#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS) || os(Linux)

    import Byte
    import Cardinal
    import Standard_Library_Extensions
    import Terminal
    import Terminal_Error
    import Kernel

    import Kernel_Terminal

    extension Console.Input {
        internal struct Reader: ~Copyable {
            let stream: Terminal.Stream
            let configuration: Configuration
            var token: Terminal.Mode.Raw.Token
            var parseBuffer: ArraySlice<Byte>
            var chunk: [Byte]
        }
    }

    extension Console.Input.Reader {

        static func start(
            stream: Terminal.Stream,
            capacity: Swift.UInt16 = 4096,
            configuration: Console.Input.Configuration
        ) throws(Console.Input.Error) -> Self {
            let token: Terminal.Mode.Raw.Token
            do throws(Terminal.Error) {
                token = try stream.mode.raw.enter()
            } catch {
                throw .terminal(error)
            }

            var reader = Self(
                stream: stream,
                configuration: configuration,
                token: token,
                parseBuffer: [],
                chunk: [Byte](repeating: Byte(bitPattern: 0), count: Swift.Int(capacity))
            )

            do throws(Console.Input.Error) {
                try reader.writeEnableSequences()
            } catch {
                reader.abandon()
                throw error
            }

            return reader
        }

        mutating func abandon() {
            do throws(Console.Input.Error) {
                try stop()
            } catch {
                return
            }
        }

        mutating func stop() throws(Console.Input.Error) {
            var writeError: Console.Input.Error?
            do throws(Console.Input.Error) {
                try writeDisableSequences()
            } catch {
                writeError = error
            }

            do throws(Terminal.Error) {
                try token.restore()
            } catch {

                throw .terminal(error)
            }

            if let writeError {
                throw writeError
            }
        }

        mutating func nextEvent() throws(Console.Input.Error) -> Terminal.Input.Event? {
            while true {

                if !parseBuffer.isEmpty {
                    do throws(Terminal.Input.Parser.Error) {
                        return try Terminal.Input.Parser.parse(&parseBuffer)
                    } catch Terminal.Input.Parser.Error.incompleteSequence {

                    } catch {
                        throw .parser(error)
                    }
                }

                if try readBytes() == .zero {
                    return nil
                }
            }
        }
    }

    extension Console.Input.Reader {

        private mutating func readBytes() throws(Console.Input.Error) -> Cardinal {
            let stream = stream
            do throws(Kernel.IO.Read.Error) {
                var span = chunk.mutableSpan
                let count = try span.withUnsafeMutableBytes { buffer throws(Kernel.IO.Read.Error) -> Cardinal in
                    try unsafe stream.read(into: buffer)
                }
                parseBuffer.append(contentsOf: chunk.prefix(count))
                return count
            } catch {
                throw .read(error)
            }
        }
    }

    extension Console.Input.Reader {

        private func writeEnableSequences() throws(Console.Input.Error) {
            if configuration.mouse {
                try write(Terminal.Mode.Mouse.Any.enable)
                try write(Terminal.Mode.Mouse.SGR.enable)
            }
            if configuration.paste {
                try write(Terminal.Mode.Paste.enable)
            }
            if configuration.kitty {
                try write(Terminal.Mode.Keyboard.enable)
            }
        }

        private func writeDisableSequences() throws(Console.Input.Error) {
            if configuration.kitty {
                try write(Terminal.Mode.Keyboard.disable)
            }
            if configuration.paste {
                try write(Terminal.Mode.Paste.disable)
            }
            if configuration.mouse {
                try write(Terminal.Mode.Mouse.SGR.disable)
                try write(Terminal.Mode.Mouse.Any.disable)
            }
        }

        private func write(_ string: Swift.String) throws(Console.Input.Error) {
            do throws(Kernel.IO.Write.Error) {
                try stream.write(string.utf8.map(Byte.init(bitPattern:)))
            } catch {
                throw .write(error)
            }
        }
    }

#endif
