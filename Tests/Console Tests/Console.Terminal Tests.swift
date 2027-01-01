#if os(Linux) || os(macOS)
    #if canImport(Glibc)
        import Glibc
    #elseif canImport(Darwin)
        import Darwin
    #endif
    import Console
    import Standard_Library_Extensions_Test_Support
    import Testing

    enum `Console.Terminal Tests` {}

    extension `Console.Terminal Tests` {
        @Suite
        struct Test {
            static let variables = ["NO_COLOR", "FORCE_COLOR", "CI", "GITHUB_ACTIONS", "GITLAB_CI", "COLORTERM", "TERM"]

            struct Unopened: Swift.Error {}

            static func openTerminal() throws(Unopened) -> (primary: Int32, secondary: Int32) {
                var (primary, secondary): (Int32, Int32) = (-1, -1)
                guard unsafe openpty(&primary, &secondary, nil, nil, nil) == 0 else { throw Unopened() }
                return (primary, secondary)
            }

            static func openPipe() throws(Unopened) -> (input: Int32, output: Int32) {
                var ends: [Int32] = [0, 0]
                guard unsafe pipe(&ends) == 0 else { throw Unopened() }
                return (ends[0], ends[1])
            }

            static func replacing<Value>(_ descriptor: Int32, with replacement: Int32, _ body: () throws -> Value) rethrows -> Value {
                let saved = dup(descriptor)
                dup2(replacement, descriptor)
                defer {
                    dup2(saved, descriptor)
                    close(saved)
                }
                return try body()
            }

            static func text(from descriptor: Int32) -> String {
                var collected: [UInt8] = []
                var buffer = [UInt8](repeating: 0, count: 4096)
                _ = fcntl(descriptor, F_SETFL, O_NONBLOCK)
                while true {
                    let count = unsafe read(descriptor, &buffer, buffer.count)
                    guard count > 0 else { break }
                    collected += buffer.prefix(count)
                }
                return String(decoding: collected, as: UTF8.self)
            }

            static func detecting(_ environment: [String: String], terminal: Bool) throws -> Console.Capability {
                var saved: [(String, String?)] = []
                for name in variables {
                    let current = unsafe getenv(name)
                    let value = unsafe current.map { unsafe String(cString: $0) }
                    saved.append((name, value))
                }
                for name in variables { _ = unsafe unsetenv(name) }
                for (name, value) in environment { _ = unsafe setenv(name, value, 1) }
                defer {
                    for (name, value) in saved {
                        if let value { _ = unsafe setenv(name, value, 1) } else { _ = unsafe unsetenv(name) }
                    }
                }
                let pipe = try openPipe()
                let pty = try openTerminal()
                defer {
                    close(pipe.input)
                    close(pipe.output)
                    close(pty.primary)
                    close(pty.secondary)
                }
                return replacing(STDIN_FILENO, with: terminal ? pty.secondary : pipe.input) {
                    Console.Capability.detect(stream: .stdin)
                }
            }

            @Test(.hang)
            func `no colour is asked for, or there is no terminal to colour`() async {
                await #expect(processExitsWith: .success) {
                    let result1 = try `Console.Terminal Tests`.Test.detecting(["NO_COLOR": "1", "FORCE_COLOR": "1"], terminal: true)
                    #expect(result1 == .none)
                    let result2 = try `Console.Terminal Tests`.Test.detecting(["TERM": "xterm"], terminal: false)
                    #expect(result2 == .none)
                    let result3 = try `Console.Terminal Tests`.Test.detecting([:], terminal: true)
                    #expect(result3 == .none)
                    let result4 = try `Console.Terminal Tests`.Test.detecting(["TERM": "dumb"], terminal: true)
                    #expect(result4 == .none)
                }
            }

            @Test(.hang)
            func `a terminal's variables say how much colour it has`() async {
                await #expect(processExitsWith: .success) {
                    let result5 = try `Console.Terminal Tests`.Test.detecting(["TERM": "xterm"], terminal: true)
                    #expect(result5 == .basic)
                    let result6 = try `Console.Terminal Tests`.Test.detecting(["CI": "1"], terminal: true)
                    #expect(result6 == .basic)
                    let result7 = try `Console.Terminal Tests`.Test.detecting(["COLORTERM": "yes", "TERM": "xterm"], terminal: true)
                    #expect(result7 == .basic)
                    let result8 = try `Console.Terminal Tests`.Test.detecting(["FORCE_COLOR": "1"], terminal: false)
                    #expect(result8 == .basic)
                    let result9 = try `Console.Terminal Tests`.Test.detecting(["FORCE_COLOR": "1", "COLORTERM": "TrueColor"], terminal: false)
                    #expect(result9 == .full)
                    let result10 = try `Console.Terminal Tests`.Test.detecting(["FORCE_COLOR": "1", "COLORTERM": "24bit"], terminal: false)
                    #expect(result10 == .full)
                    let result11 = try `Console.Terminal Tests`.Test.detecting(["TERM": "xterm-256color"], terminal: true).color
                    #expect(result11 == .palette8)
                    let result12 = try `Console.Terminal Tests`.Test.detecting(["TERM": "xterm-direct"], terminal: true)
                    #expect(result12 == .full)
                    let result13 = try `Console.Terminal Tests`.Test.detecting(["TERM": "vte"], terminal: true)
                    #expect(result13 == .full)
                }
            }

            @Test(.hang)
            func `keys typed on a terminal are read, with the reporting modes switched on and off around them`() async {
                await #expect(processExitsWith: .success) {
                    let terminal = try `Console.Terminal Tests`.Test.openTerminal()
                    defer {
                        close(terminal.primary)
                        close(terminal.secondary)
                    }
                    let typed: [UInt8] = [0x61, 0x1B, 0x5B, 0x41]
                    var events: [Terminal.Input.Event] = []
                    try `Console.Terminal Tests`.Test.replacing(STDIN_FILENO, with: terminal.secondary) {
                        try Console.Input.events(configuration: .full) { next throws(Console.Input.Error) in
                            _ = typed.withUnsafeBytes { unsafe write(terminal.primary, $0.baseAddress, $0.count) }
                            while events.count < 2, let event = try next() { events.append(event) }
                        }
                    }
                    let written = `Console.Terminal Tests`.Test.text(from: terminal.primary)
                    #expect(events == [.key(Terminal.Input.Key(code: .character("a"))), .key(Terminal.Input.Key(code: .up))])
                    #expect(written.contains(Terminal.Mode.Paste.enable))
                    #expect(written.contains(Terminal.Mode.Paste.disable))
                    #expect(written.contains(Terminal.Mode.Mouse.SGR.enable))
                    #expect(written.contains(Terminal.Mode.Mouse.SGR.disable))
                    #expect(written.contains(Terminal.Mode.Keyboard.enable))
                    #expect(written.contains(Terminal.Mode.Keyboard.disable))
                }
            }

            @Test(.hang)
            func `an error message goes to standard error`() async {
                await #expect(processExitsWith: .success) {
                    let pipe = try `Console.Terminal Tests`.Test.openPipe()
                    defer { close(pipe.input) }
                    `Console.Terminal Tests`.Test.replacing(STDERR_FILENO, with: pipe.output) { Console.Output.error("console-error-text") }
                    close(pipe.output)
                    #expect(`Console.Terminal Tests`.Test.text(from: pipe.input).contains("console-error-text"))
                }
            }

            @Test(.hang)
            func `an error message is written whole, also after a NUL`() async {
                await #expect(processExitsWith: .success) {
                    let pipe = try `Console.Terminal Tests`.Test.openPipe()
                    defer { close(pipe.input) }
                    `Console.Terminal Tests`.Test.replacing(STDERR_FILENO, with: pipe.output) { Console.Output.error("before\0after") }
                    close(pipe.output)
                    #expect(`Console.Terminal Tests`.Test.text(from: pipe.input).contains("before\0after"))
                }
            }

            @Test(.hang)
            func `flushing sends what standard output holds back`() async {
                await #expect(processExitsWith: .success) {
                    let pipe = try `Console.Terminal Tests`.Test.openPipe()
                    defer { close(pipe.input) }
                    `Console.Terminal Tests`.Test.replacing(STDOUT_FILENO, with: pipe.output) {
                        print("console-flush-text", terminator: "")
                        Console.Output.flush()
                    }
                    close(pipe.output)
                    #expect(`Console.Terminal Tests`.Test.text(from: pipe.input).contains("console-flush-text"))
                }
            }
        }
    }

    enum `Console.Colour Tests` {}

    extension `Console.Colour Tests` {
        @Suite
        struct Test {
            static let eight = Console.Capability(color: .palette8, cursorControl: true, alternateScreen: true)

            @Test
            func `attributes are written in the order of their numbers`() {
                let style = Console.Style(attributes: [.underline, .bold])
                #expect(style.sequence(for: .full).hasSuffix("[1;4m"))
            }

            @Test
            func `each colour of the palette has its own number, on the letters and behind them`() {
                func codes(_ style: (ECMA.`48`.SGR.Color) -> Console.Style) -> [String] {
                    ECMA.`48`.SGR.Color.Palette.allCases.map { style(.palette($0)).sequence(for: .basic) }
                }
                #expect(
                    codes { Console.Style(foreground: $0) }
                        == (Array(30...37) + Array(90...97)).map { "\u{1B}[\($0)m" }
                )
                #expect(
                    codes { Console.Style(background: $0) }
                        == (Array(40...47) + Array(100...107)).map { "\u{1B}[\($0)m" }
                )
            }

            @Test
            func `a colour of the letters is brought down to what the terminal can show`() {
                func foreground(_ color: ECMA.`48`.SGR.Color) -> String {
                    Console.Style(foreground: color).sequence(for: .basic)
                }
                #expect(foreground(.extended(9)) == "\u{1B}[31m")
                #expect(foreground(.extended(255)) == "\u{1B}[37m")
                #expect(foreground(.rgb(r: 255, g: 0, b: 0)) == "\u{1B}[31m")
                #expect(foreground(.rgb(r: 255, g: 255, b: 255)) == "\u{1B}[97m")
                #expect(foreground(.rgb(r: 0, g: 255, b: 255)) == "\u{1B}[96m")
                #expect(foreground(.rgb(r: 63, g: 63, b: 63)) == "\u{1B}[30m")
            }

            @Test
            func `a terminal without colour gets no reset`() {
                #expect(Console.Style.reset(for: .none).isEmpty)
                #expect(Console.Style.bold.apply(to: "text", capability: .none) == "text")
            }

            @Test
            func `a background colour is brought down to what the terminal can show`() {
                func background(_ color: ECMA.`48`.SGR.Color, _ capability: Console.Capability) -> String {
                    Console.Style(background: color).sequence(for: capability)
                }
                #expect(background(.palette(.red), .basic).hasSuffix("[41m"))
                #expect(background(.palette(.brightRed), .basic).hasSuffix("[101m"))
                #expect(background(.extended(9), .basic).hasSuffix("[41m"))
                #expect(background(.extended(9), Self.eight).hasSuffix("[48;5;9m"))
                #expect(background(.rgb(r: 255, g: 0, b: 0), .full).hasSuffix("[48;2;255;0;0m"))
                #expect(background(.rgb(r: 255, g: 0, b: 0), Self.eight).hasSuffix("[48;5;196m"))
                #expect(background(.rgb(r: 255, g: 0, b: 0), .basic).hasSuffix("[41m"))
                #expect(background(.rgb(r: 255, g: 255, b: 255), .basic).hasSuffix("[107m"))
                #expect(background(.rgb(r: 10, g: 10, b: 10), .basic).hasSuffix("[40m"))
            }
        }
    }
#endif
