#if os(Linux) || os(macOS)
    #if canImport(Glibc)
        import Glibc
    #elseif canImport(Darwin)
        import Darwin
    #endif
    import Kernel_Terminal
    import Standard_Library_Extensions_Test_Support
    import Testing

    @testable import Console

    extension `Console.Terminal Tests`.Test {
        static func isRaw(_ descriptor: Int32) -> Bool {
            var attributes = termios()
            _ = unsafe tcgetattr(descriptor, &attributes)
            return attributes.c_lflag & tcflag_t(ICANON) == 0
        }

        static func failure<Value>(_ body: () throws(Console.Input.Error) -> Value) -> Console.Input.Error? {
            do throws(Console.Input.Error) {
                _ = try body()
                return nil
            } catch {
                return error
            }
        }

        static func readOnly(_ descriptor: Int32) throws(Unopened) -> Int32 {
            guard let name = unsafe ttyname(descriptor) else { throw Unopened() }
            let opened = unsafe open(name, O_RDONLY | O_NOCTTY)
            guard opened >= 0 else { throw Unopened() }
            return opened
        }

        @Test(.hang)
        func `events of an input that is no terminal are refused`() async {
            await #expect(processExitsWith: .success) {
                let pipe = try `Console.Terminal Tests`.Test.openPipe()
                defer {
                    close(pipe.input)
                    close(pipe.output)
                }
                let failure = `Console.Terminal Tests`.Test.replacing(STDIN_FILENO, with: pipe.input) {
                    `Console.Terminal Tests`.Test.failure { () throws(Console.Input.Error) in try Console.Input.events { _ in } }
                }
                guard case .terminal(let error) = failure else {
                    Issue.record("Expected .terminal, not \(String(describing: failure))")
                    return
                }
                #expect(error.operation == .enterRaw)
            }
        }

        @Test(.hang)
        func `a terminal that takes no reporting modes is refused and left as it was`() async {
            await #expect(processExitsWith: .success) {
                let terminal = try `Console.Terminal Tests`.Test.openTerminal()
                let readable = try `Console.Terminal Tests`.Test.readOnly(terminal.secondary)
                defer {
                    close(terminal.primary)
                    close(terminal.secondary)
                    close(readable)
                }
                let failure = `Console.Terminal Tests`.Test.replacing(STDIN_FILENO, with: readable) {
                    `Console.Terminal Tests`.Test.failure { () throws(Console.Input.Error) in try Console.Input.events { _ in } }
                }
                guard case .write = failure else {
                    Issue.record("Expected .write, not \(String(describing: failure))")
                    return
                }
                #expect(!`Console.Terminal Tests`.Test.isRaw(terminal.secondary))
            }
        }

        @Test(.hang)
        func `a reader that cannot switch the reporting modes off says so, and leaves raw mode all the same`() async {
            await #expect(processExitsWith: .success) {
                let terminal = try `Console.Terminal Tests`.Test.openTerminal()
                let readable = try `Console.Terminal Tests`.Test.readOnly(terminal.secondary)
                defer {
                    close(terminal.primary)
                    close(terminal.secondary)
                    close(readable)
                }
                let failure = try `Console.Terminal Tests`.Test.replacing(STDIN_FILENO, with: terminal.secondary) {
                    var reader = try Console.Input.Reader.start(stream: .stdin, configuration: .default)
                    #expect(`Console.Terminal Tests`.Test.isRaw(terminal.secondary))
                    dup2(readable, STDIN_FILENO)
                    return `Console.Terminal Tests`.Test.failure { () throws(Console.Input.Error) in try reader.stop() }
                }
                guard case .write = failure else {
                    Issue.record("Expected .write, not \(String(describing: failure))")
                    return
                }
                #expect(!`Console.Terminal Tests`.Test.isRaw(terminal.secondary))
            }
        }

        @Test(.hang)
        func `a terminal that hangs up ends the events, and the reader says that it cannot be restored`() async {
            await #expect(processExitsWith: .success) {
                let terminal = try `Console.Terminal Tests`.Test.openTerminal()
                defer { close(terminal.secondary) }
                try `Console.Terminal Tests`.Test.replacing(STDIN_FILENO, with: terminal.secondary) {
                    var reader = try Console.Input.Reader.start(stream: .stdin, configuration: .default)
                    close(terminal.primary)
                    let result1 = try reader.nextEvent()
                    #expect(result1 == nil)
                    let failure = `Console.Terminal Tests`.Test.failure { () throws(Console.Input.Error) in try reader.stop() }
                    guard case .terminal(let error) = failure else {
                        Issue.record("Expected .terminal, not \(String(describing: failure))")
                        return
                    }
                    #expect(error.operation == .exitRaw)
                }
            }
        }

        @Test(.hang)
        func `a terminal that has nothing to read now is a read error`() async {
            await #expect(processExitsWith: .success) {
                let terminal = try `Console.Terminal Tests`.Test.openTerminal()
                defer {
                    close(terminal.primary)
                    close(terminal.secondary)
                }
                _ = fcntl(terminal.secondary, F_SETFL, O_RDWR | O_NONBLOCK)
                let failure = `Console.Terminal Tests`.Test.replacing(STDIN_FILENO, with: terminal.secondary) {
                    `Console.Terminal Tests`.Test.failure { () throws(Console.Input.Error) in
                        try Console.Input.events { next throws(Console.Input.Error) in _ = try next() }
                    }
                }
                guard case .read = failure else {
                    Issue.record("Expected .read, not \(String(describing: failure))")
                    return
                }
                #expect(!`Console.Terminal Tests`.Test.isRaw(terminal.secondary))
            }
        }

        @Test(.hang)
        func `a sequence that means nothing is refused once, and the keys after it are read`() async {
            await #expect(processExitsWith: .success) {
                let terminal = try `Console.Terminal Tests`.Test.openTerminal()
                defer {
                    close(terminal.primary)
                    close(terminal.secondary)
                }
                let typed: [UInt8] = [0x1B, 0x0D, 0x62]
                var events: [Terminal.Input.Event] = []
                var refused: Console.Input.Error?
                try `Console.Terminal Tests`.Test.replacing(STDIN_FILENO, with: terminal.secondary) {
                    try Console.Input.events { next throws(Console.Input.Error) in
                        _ = typed.withUnsafeBytes { unsafe write(terminal.primary, $0.baseAddress, $0.count) }
                        do throws(Console.Input.Error) { _ = try next() } catch { refused = error }
                        while events.count < 2, let event = try next() { events.append(event) }
                    }
                }
                #expect(refused == .parser(.unrecognizedSequence))
                #expect(events == [.key(Terminal.Input.Key(code: .enter)), .key(Terminal.Input.Key(code: .character("b")))])
            }
        }

        @Test(.hang)
        func `each reporting mode is switched on and off by its own setting`() async {
            await #expect(processExitsWith: .success) {
                func written(_ configuration: Console.Input.Configuration) throws -> String {
                    let terminal = try `Console.Terminal Tests`.Test.openTerminal()
                    defer {
                        close(terminal.primary)
                        close(terminal.secondary)
                    }
                    try `Console.Terminal Tests`.Test.replacing(STDIN_FILENO, with: terminal.secondary) {
                        try Console.Input.events(configuration: configuration) { _ in }
                    }
                    return `Console.Terminal Tests`.Test.text(from: terminal.primary)
                }
                typealias Mode = Terminal.Mode
                let result2 = try written(Console.Input.Configuration(mouse: false, paste: false, kitty: false)).isEmpty
                #expect(result2)
                #expect(
                    try written(Console.Input.Configuration(mouse: true, paste: false, kitty: false))
                        == Mode.Mouse.`Any`.enable + Mode.Mouse.SGR.enable + Mode.Mouse.SGR.disable + Mode.Mouse.`Any`.disable
                )
                #expect(
                    try written(Console.Input.Configuration(mouse: false, paste: true, kitty: false))
                        == Mode.Paste.enable + Mode.Paste.disable
                )
                #expect(
                    try written(Console.Input.Configuration(mouse: false, paste: false, kitty: true))
                        == Mode.Keyboard.enable + Mode.Keyboard.disable
                )
            }
        }
    }
#endif
