#if os(Linux) || os(macOS)
    #if canImport(Glibc)
        import Glibc
    #elseif canImport(Darwin)
        import Darwin
    #endif
    import Console
    import Testing

    extension `Console.Terminal Tests`.Test {
        struct Refused: Swift.Error {}

        struct Held: _Concurrency::Clock {
            let shown: AsyncStream<Void>.Continuation

            var now: ContinuousClock.Instant { ContinuousClock().now }

            var minimumResolution: Duration { .zero }

            func sleep(until deadline: ContinuousClock.Instant, tolerance: Duration?) async throws {
                shown.yield()
                let (never, end) = AsyncStream<Never>.makeStream()
                for await _ in never {}
                end.finish()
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

        @Test(.timeLimit(.minutes(1)))
        func `a status writes only its start and its end where there is no terminal`() async throws {
            let written = try await Self.piped { status in
                try status.begin("Copy")
                try status.update("Copy half way")
                try status.finish("Copy", as: .success)
            }
            #expect(written.contains("Copy [...]\n"))
            #expect(written.contains("[Done]"))
            #expect(!written.contains("half way"))
        }

        @Test(.timeLimit(.minutes(1)))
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
        }

        @Test(.timeLimit(.minutes(1)))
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
    }
#endif
