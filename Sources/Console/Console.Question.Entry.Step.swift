#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS) || os(Linux)
    import Terminal

    extension Console.Question.Entry {

        internal enum Step: Hashable {

            case more

            case complete

            case cancelled

            case ended
        }
    }
#endif
