public import Cardinal

#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS) || os(Linux)
    import Kernel
#endif

extension Console {

    public struct Activity: Sendable, Hashable {

        public let title: Swift.String

        public let frames: [Swift.String]

        public init(_ title: Swift.String, frames: [Swift.String] = ["|", "/", "-", "\\"]) {
            self.title = title
            self.frames = frames
        }
    }
}

extension Console.Activity {

    public func line(at tick: Cardinal) -> Swift.String {
        guard !frames.isEmpty else { return title }
        return "\(title) \(frames[Swift.Int(Swift.UInt(tick) % Swift.UInt(frames.count))])"
    }
}

#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS) || os(Linux)

    extension Console.Activity {

        public func during<Value, Failure: Swift.Error>(
            on status: Console.Status = Console.Status(),
            every interval: Swift.Duration = .milliseconds(80),
            clock: some _Concurrency::Clock<Swift.Duration> = ContinuousClock(),
            _ body: () async throws(Failure) -> Value
        ) async throws(Failure) -> Value {
            show { () throws(Kernel.IO.Write.Error) in try status.begin(title) }
            let ticker = Task { @concurrent in
                await animate(on: status, every: interval, clock: clock)
            }
            let outcome: Swift.Result<Value, Failure>
            do throws(Failure) {
                outcome = .success(try await body())
            } catch {
                outcome = .failure(error)
            }
            ticker.cancel()
            await ticker.value
            switch outcome {
            case .success(let value):
                show { () throws(Kernel.IO.Write.Error) in try status.finish(title, as: .success) }
                return value

            case .failure(let error):
                show { () throws(Kernel.IO.Write.Error) in try status.finish(title, as: .failure) }
                throw error
            }
        }
    }

    extension Console.Activity {

        private func animate(
            on status: Console.Status,
            every interval: Swift.Duration,
            clock: some _Concurrency::Clock<Swift.Duration>
        ) async {
            var tick = Swift.UInt.zero
            while !Task.isCancelled {
                do {
                    try status.update(line(at: Cardinal(tick)))
                    try await clock.sleep(for: Swift.min(interval, .seconds(Swift.Int32.max)))
                } catch {
                    return
                }
                tick &+= 1
            }
        }

        private func show(_ write: () throws(Kernel.IO.Write.Error) -> Void) {
            do throws(Kernel.IO.Write.Error) {
                try write()
            } catch {
                return
            }
        }
    }

#endif
