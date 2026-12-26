#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS) || os(Linux)

    extension Console.Question {

        public enum Answer: Hashable, CaseIterable, Sendable {

            case yes

            case no
        }
    }

    extension Console.Question.Answer {

        internal init?(reply: Swift.String) {
            switch reply.lowercased() {
            case "y", "yes": self = .yes
            case "n", "no": self = .no
            default: return nil
            }
        }
    }

#endif
