#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS) || os(Linux)

    public import Byte
    import Cardinal
    import Kernel

    extension Console.Input {

        public static func bytes(
            from lent: Kernel.Descriptor.Lent = .standardInput
        ) throws(Error) -> [Byte] {
            var bytes: [Byte] = []
            var chunk = [Byte](repeating: Byte(bitPattern: 0), count: 4096)

            while true {
                let count: Cardinal
                do throws(Kernel.IO.Read.Error) {
                    var span = chunk.mutableSpan
                    count = try Kernel.IO.Read.read(lent, into: &span)
                } catch {
                    throw .read(error)
                }

                if count == .zero {
                    return bytes
                }
                bytes.append(contentsOf: chunk.prefix(count))
            }
        }
    }

#endif
