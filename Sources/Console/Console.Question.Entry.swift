#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS) || os(Linux)

    import Terminal

    extension Console.Question {

        internal struct Entry {

            internal var text: Swift.String = ""
        }
    }

    extension Console.Question.Entry {

        internal mutating func apply(_ event: Terminal.Input.Event) -> Step {
            switch event {
            case .key(let key):
                return apply(key)

            case .paste, .mouse, .resize:
                return .more
            }
        }

        private mutating func apply(_ key: Terminal.Input.Key) -> Step {
            if key.modifiers.contains(.control) {
                switch key.code {
                case .character("c"): return .cancelled
                case .character("d"): return text.isEmpty ? .ended : .more
                case .character("j"): return .complete
                default: return .more
                }
            }
            switch key.code {
            case .enter:
                return .complete

            case .backspace:
                if !text.isEmpty {
                    text.removeLast()
                }

            case .tab:
                text.append("\t")

            case .character(let scalar) where !key.modifiers.contains(.alt):
                text.unicodeScalars.append(scalar)

            default:
                break
            }
            return .more
        }
    }

#endif
