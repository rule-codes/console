#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS) || os(Linux)

    import Byte
    import Kernel
    import Testing

    import Console

    @Suite
    struct `Console.Input.bytes Tests` {

        @Test
        func `a pipe that holds more than one buffer is read to its end`() throws {
            let written = (0..<10_000).map { Byte(bitPattern: UInt8(truncatingIfNeeded: $0)) }
            let pipe = try Kernel.Pipe.pipe()
            let count = try written.withUnsafeBytes { bytes in
                try unsafe Kernel.IO.Write.write(pipe.write, from: bytes)
            }
            #expect(count == 10_000)
            let lent = Kernel.Descriptor.Lent(pipe.read)
            let readEnd = try ISO.`9945`.Kernel.Pipe.Close.write(pipe)

            let read = try Console.Input.bytes(from: lent)

            #expect(read == written)
            _ = readEnd
        }

        @Test
        func `an input that cannot be read is a read error`() throws {
            let pipe = try Kernel.Pipe.pipe()
            let lent = Kernel.Descriptor.Lent(pipe.write)
            do throws(Console.Input.Error) {
                _ = try Console.Input.bytes(from: lent)
                Issue.record("Expected an error")
            } catch {
                guard case .read = error else {
                    Issue.record("Expected .read, not \(error)")
                    return
                }
            }
            _ = pipe
        }

        @Test
        func `an empty pipe gives no bytes`() throws {
            let pipe = try Kernel.Pipe.pipe()
            let lent = Kernel.Descriptor.Lent(pipe.read)
            let readEnd = try ISO.`9945`.Kernel.Pipe.Close.write(pipe)

            #expect(try Console.Input.bytes(from: lent).isEmpty)
            _ = readEnd
        }
    }

#endif
