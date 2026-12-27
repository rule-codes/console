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
        static func answering<Value>(_ typed: String, _ body: (Console.Question) throws -> Value) throws -> (value: Value, written: String) {
            let answers = try openPipe()
            let shown = try openPipe()
            defer {
                close(answers.input)
                close(shown.input)
            }
            let bytes = [UInt8](typed.utf8)
            _ = bytes.withUnsafeBytes { unsafe write(answers.output, $0.baseAddress, $0.count) }
            close(answers.output)
            defer { close(shown.output) }
            let value = try replacing(STDIN_FILENO, with: answers.input) {
                try replacing(STDOUT_FILENO, with: shown.output) {
                    try body(Console.Question(output: .stdout))
                }
            }
            return (value, text(from: shown.input))
        }

        static func typing(_ typed: String) throws -> (entered: Result<String, Console.Question.Error>, shown: String) {
            let terminal = try openTerminal()
            defer {
                close(terminal.primary)
                close(terminal.secondary)
            }
            return try replacing(STDIN_FILENO, with: terminal.secondary) {
                var token = try Terminal.Stream.stdin.mode.raw.enter()
                let bytes = [UInt8](typed.utf8)
                _ = bytes.withUnsafeBytes { unsafe write(terminal.primary, $0.baseAddress, $0.count) }
                let shown = try openPipe()
                defer { close(shown.input) }
                let entered = replacing(STDOUT_FILENO, with: shown.output) {
                    Result { () throws(Console.Question.Error) -> String in
                        try Console.Question(output: .stdout).hidden("Password:")
                    }
                }
                close(shown.output)
                try token.restore()
                return (entered, text(from: shown.input) + text(from: terminal.primary))
            }
        }

        @Test
        func `a question reads one line for each answer until the input ends`() throws {
            let asked = try Self.answering("Ada\r\nLovelace") { question in
                print("Before. ", terminator: "")
                let first = try question.text("Name?")
                let last = try question.text("Surname?")
                #expect(throws: Console.Question.Error.ended) { try question.text("Title?") }
                return [first, last]
            }
            #expect(asked.value == ["Ada", "Lovelace"])
            #expect(asked.written.contains("Before. Name? \nSurname? \nTitle? "))
        }

        @Test
        func `a hidden answer is read as a line when no terminal is there to show it`() throws {
            let asked = try Self.answering("s3cret\n") { try $0.hidden("Password:") }
            #expect(asked.value == "s3cret")
            #expect(!asked.written.contains("s3cret"))
        }

        @Test
        func `a hidden answer typed on a terminal is edited and never shown`() throws {
            let typed = try Self.typing("pa\u{7F}sswörd\u{1B}[A\u{1B}x\t!\n")
            #expect(try typed.entered.get() == "psswörd\t!")
            #expect(typed.shown == "Password: \n")
        }

        @Test
        func `a key the terminal sends that means nothing here is passed over`() throws {
            #expect(try Self.typing("a\u{1B}\rb\r").entered == .success("ab"))
        }

        @Test
        func `control C cancels a hidden answer and control D ends an empty one`() throws {
            let cancelled = try Self.typing("ab\u{3}")
            #expect(cancelled.entered == .failure(.cancelled))
            #expect(cancelled.shown == "Password: \n")
            #expect(try Self.typing("\u{4}").entered == .failure(.ended))
        }

        @Test
        func `a paste, another control key and control D after a letter add nothing to a hidden answer`() throws {
            let typed = try Self.typing("ab\u{4}c\u{1}d\u{1B}[200~x\u{1B}[201~\r")
            #expect(typed.entered == .success("abcd"))
        }

        @Test(.hang)
        func `the terminal shows what is typed again after a hidden answer`() throws {
            let terminal = try Self.openTerminal()
            defer {
                close(terminal.primary)
                close(terminal.secondary)
            }
            let typed: [UInt8] = [0x61, 0x62, 0x0A]
            _ = typed.withUnsafeBytes { unsafe write(terminal.primary, $0.baseAddress, $0.count) }
            let entered = try Self.replacing(STDIN_FILENO, with: terminal.secondary) {
                try Console.Question(output: .stdin).hidden("Password:")
            }
            #expect(entered == "ab")
            #expect(!Self.isRaw(terminal.secondary))
        }

        static func refused(_ descriptor: Int32, _ body: () throws(Console.Question.Error) -> String) -> Console.Input.Error? {
            replacing(STDIN_FILENO, with: descriptor) {
                do throws(Console.Question.Error) {
                    _ = try body()
                    return nil
                } catch {
                    guard case .input(let error) = error else { return nil }
                    return error
                }
            }
        }

        @Test
        func `a question says whether its prompt or its reply failed`() throws {
            let pipe = try Self.openPipe()
            defer {
                close(pipe.input)
                close(pipe.output)
            }
            let question = Console.Question(output: .stdin)
            let unasked = Self.refused(pipe.input) { () throws(Console.Question.Error) in try question.text("Name?") }
            guard case .write = unasked else {
                Issue.record("Expected .write, not \(String(describing: unasked))")
                return
            }
            let unread = Self.refused(pipe.output) { () throws(Console.Question.Error) in try question.text("Name?") }
            guard case .read = unread else {
                Issue.record("Expected .read, not \(String(describing: unread))")
                return
            }
        }

        @Test
        func `a hidden answer is refused where the terminal cannot hide it or cannot be read`() throws {
            let pipe = try Self.openPipe()
            let terminal = try Self.openTerminal()
            defer {
                close(pipe.input)
                close(pipe.output)
                close(terminal.primary)
                close(terminal.secondary)
            }
            let question = Console.Question(output: .stdin)
            let shown = Self.refused(pipe.input) { () throws(Console.Question.Error) in try question.concealed() }
            guard case .terminal = shown else {
                Issue.record("Expected .terminal, not \(String(describing: shown))")
                return
            }
            _ = fcntl(terminal.secondary, F_SETFL, O_RDWR | O_NONBLOCK)
            let unread = Self.refused(terminal.secondary) { () throws(Console.Question.Error) in
                try question.hidden("Password:")
            }
            guard case .read = unread else {
                Issue.record("Expected .read, not \(String(describing: unread))")
                return
            }
        }

        @Test
        func `a hidden answer ends when the terminal hangs up`() throws {
            let terminal = try Self.openTerminal()
            defer { close(terminal.secondary) }
            try Self.replacing(STDIN_FILENO, with: terminal.secondary) {
                var reader = try Console.Input.Reader.start(
                    stream: .stdin,
                    configuration: Console.Input.Configuration(mouse: false, paste: false, kitty: false)
                )
                close(terminal.primary)
                #expect(throws: Console.Question.Error.ended) { try Console.Question().entry(from: &reader) }
            }
        }

        @Test
        func `yes or no is asked again until the reply is one of them`() throws {
            let asked = try Self.answering("maybe\nYES\nn\n\n\n") { question in
                [
                    try question.confirmation("Go on?"),
                    try question.confirmation("Again?"),
                    try question.confirmation("Stop?", default: .no),
                    try question.confirmation("Keep?", default: .yes),
                ]
            }
            #expect(asked.value == [.yes, .no, .no, .yes])
            #expect(asked.written.contains("Go on? [y/n] \nGo on? [y/n] "))
            #expect(asked.written.contains("Stop? [y/N] "))
            #expect(asked.written.contains("Keep? [Y/n] "))
        }

        @Test
        func `a choice lists the options and takes the number of one`() throws {
            let asked = try Self.answering("0\n3\nblue\n2\n") { question in
                try question.choice("Colour?", of: [1, 2]) { $0 == 1 ? "red" : "blue" }
            }
            #expect(asked.value == 2)
            #expect(asked.written.contains("Colour?\n1) red\n2) blue\n> "))
            #expect(throws: Console.Question.Error.empty) {
                try Console.Question().choice("None?", of: [String]()) { $0 }
            }
        }
    }
#endif
