#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS) || os(Linux)

    extension Console.Status {

        public enum Outcome: Hashable, CaseIterable, Sendable {

            case success

            case failure
        }
    }

#endif
