#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS) || os(Linux)

    extension Console.Question {

        public enum Error: Swift.Error, Sendable {

            case ended

            case cancelled

            case empty

            case input(Console.Input.Error)
        }
    }

    extension Console.Question.Error: Swift.Equatable {}

#endif
