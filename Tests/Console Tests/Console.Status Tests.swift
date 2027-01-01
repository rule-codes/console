#if os(Linux) || os(macOS)
    #if canImport(Glibc)
        import Glibc
    #elseif canImport(Darwin)
        import Darwin
    #endif
    import Console
    import Standard_Library_Extensions_Test_Support
    import Testing

    extension `Console.Terminal Tests`.Test {
        struct Refused: Swift.Error {}

        struct Held: _Concurrency::Clock {
            struct Instant: InstantProtocol {
                var offset: Duration = .zero

                func advanced(by duration: Duration) -> Self { Self(offset: offset + duration) }

                func duration(to other: Self) -> Duration { other.offset - offset }

                static func < (lhs: Self, rhs: Self) -> Bool { lhs.offset < rhs.offset }
            }

            let shown: AsyncStream<Void>.Continuation

            var steps = AsyncStream<Void> { _ in }

            var now: Instant { Instant() }

            var minimumResolution: Duration { .zero }

            func sleep(until deadline: Instant, tolerance: Duration?) async throws {
                shown.yield()
                for await _ in steps { return }
                try Task.checkCancellation()
            }
        }

        static func piped(_ body: (Console.Status) async throws -> Void) async throws -> String {
            let shown = try openPipe()
            defer { close(shown.input) }
            let saved = dup(STDOUT_FILENO)
            dup2(shown.output, STDOUT_FILENO)
            close(shown.output)
            defer { close(saved) }
            do throws(any Swift.Error) {
                try await body(Console.Status(output: .stdout))
            } catch {
                dup2(saved, STDOUT_FILENO)
                throw error
            }
            dup2(saved, STDOUT_FILENO)
            return text(from: shown.input)
        }

        @Test(.hang)
        func `a status writes only its start and its end where there is no terminal`() async throws {
            let written = try await Self.piped { status in
                try status.begin("Copy")
                try status.update("Copy half way")
                try status.finish("Copy", as: .success)
            }
            #expect(written.contains("Copy [...]\n"))
            #expect(written.contains("[Done]"))
            #expect(!written.contains("half way"))
            #expect(!written.contains("\r"))
        }

        @Test(.hang)
        func `a status comes after what the program printed before it`() async throws {
            let written = try await Self.piped { status in
                print("Before. ", terminator: "")
                try status.begin("Copy")
            }
            #expect(written.contains("Before. Copy [...]\n"))
        }

        @Test(.hang)
        func `work goes on where its status cannot be written`() async throws {
            let pipe = try Self.openPipe()
            defer {
                close(pipe.input)
                close(pipe.output)
            }
            let saved = dup(STDIN_FILENO)
            dup2(pipe.input, STDIN_FILENO)
            defer {
                dup2(saved, STDIN_FILENO)
                close(saved)
            }
            let status = Console.Status(output: .stdin)
            #expect(throws: Kernel.IO.Write.Error.self) { try status.begin("Copy") }
            #expect(await Console.Activity("Copy").during(on: status) { 7 } == 7)
        }

        @Test(.hang)
        func `an activity returns what its work returns and says how it ended`() async throws {
            let written = try await Self.piped { status in
                let value = await Console.Activity("Fetch").during(on: status) { 7 }
                #expect(value == 7)
                await #expect(throws: Refused.self) {
                    try await Console.Activity("Send").during(on: status) { () throws(Refused) in throw Refused() }
                }
            }
            #expect(written.contains("Fetch [...]\n"))
            #expect(written.contains("[Done]"))
            #expect(written.contains("Send [...]\n"))
            #expect(written.contains("[Failed]"))
        }

        @Test
        func `a status rewrites one line of a terminal and keeps it inside the window`() throws {
            var (primary, secondary): (Int32, Int32) = (-1, -1)
            var window = winsize()
            window.ws_row = 24
            window.ws_col = 9
            try #require(unsafe openpty(&primary, &secondary, nil, nil, &window) == 0)
            defer {
                close(primary)
                close(secondary)
            }
            try Self.replacing(STDOUT_FILENO, with: secondary) {
                let status = Console.Status(output: .stdout)
                try status.begin("Copy")
                try status.update("Copy [=====     ] 50%")
                try status.finish("Copy", as: .failure)
            }
            let written = Self.text(from: primary)
            #expect(written.hasPrefix("\rCopy [==\u{1B}[0K"))
            #expect(written.contains("[Failed]"))
            #expect(!written.contains("[...]"))
            #expect(written.contains("\u{1B}[0K\rCopy "))
            #expect(written.hasSuffix("\u{1B}[0K\r\n"))
        }

        @Test(arguments: [(UInt16(1), "\rCopy\u{1B}[0K"), (2, "\rC\u{1B}[0K"), (0, "\rCopy\u{1B}[0K")])
        func `a window of one column, or of unknown width, shows the line whole`(columns: UInt16, expected: String) throws {
            var (primary, secondary): (Int32, Int32) = (-1, -1)
            var window = winsize()
            window.ws_col = columns
            try #require(unsafe openpty(&primary, &secondary, nil, nil, &window) == 0)
            defer {
                close(primary)
                close(secondary)
            }
            try Self.replacing(STDIN_FILENO, with: secondary) { try Console.Status(output: .stdin).update("Copy") }
            #expect(Self.text(from: primary) == expected)
        }

        @Test(.hang)
        func `an activity on a terminal shows its sign while the work runs`() async throws {
            let terminal = try Self.openTerminal()
            defer {
                close(terminal.primary)
                close(terminal.secondary)
            }
            let saved = dup(STDOUT_FILENO)
            dup2(terminal.secondary, STDOUT_FILENO)
            defer { close(saved) }
            let (frames, shown) = AsyncStream<Void>.makeStream()
            let status = Console.Status(output: .stdout)
            let seen = await Console.Activity("Wait", frames: ["*"]).during(on: status, clock: Held(shown: shown)) {
                for await _ in frames { break }
                return Self.text(from: terminal.primary)
            }
            dup2(saved, STDOUT_FILENO)
            #expect(seen.contains("\rWait *"))
            #expect(Self.text(from: terminal.primary).contains("[Done]"))
        }

        static func frames(every interval: Duration, seen count: Int) async throws -> String {
            let terminal = try openTerminal()
            defer {
                close(terminal.primary)
                close(terminal.secondary)
            }
            let saved = dup(STDIN_FILENO)
            dup2(terminal.secondary, STDIN_FILENO)
            defer {
                dup2(saved, STDIN_FILENO)
                close(saved)
            }
            let (frames, shown) = AsyncStream<Void>.makeStream()
            let (steps, step) = AsyncStream<Void>.makeStream()
            for _ in 1..<count { step.yield() }
            let clock = Held(shown: shown, steps: steps)
            return await Console.Activity("Wait", frames: ["*", "+"])
                .during(on: Console.Status(output: .stdin), every: interval, clock: clock) {
                    var left = count
                    for await _ in frames {
                        left -= 1
                        if left == 0 { break }
                    }
                    return text(from: terminal.primary)
                }
        }

        @Test(.hang)
        func `an activity shows its next frame after each interval`() async throws {
            let seen = try await Self.frames(every: .milliseconds(80), seen: 3)
            #expect(seen == "\rWait *\u{1B}[0K\rWait +\u{1B}[0K\rWait *\u{1B}[0K")
        }

        @Test(.hang)
        func `an activity takes the longest interval there is`() async throws {
            let seen = try await Self.frames(every: Duration(attoseconds: Int128.max), seen: 1)
            #expect(seen == "\rWait *\u{1B}[0K")
        }
    }
#endif
