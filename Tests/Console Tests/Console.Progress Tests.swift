import Cardinal
import Console
import Testing

enum `Console.Progress Tests` {}

extension `Console.Progress Tests` {
    @Suite struct Test {
        @Test
        func `the bar fills with what is completed and no further than the total`() {
            var progress = Console.Progress("Copy", total: 8)
            #expect(progress.line(width: 4) == "Copy [    ] 0%")
            progress.advance(to: 3)
            #expect(progress.line(width: 4) == "Copy [=   ] 37%")
            progress.advance(to: 20)
            #expect(progress.completed == 8)
            #expect(progress.line(width: 4) == "Copy [====] 100%")
        }

        @Test
        func `the share is exact up to the largest total`() {
            var progress = Console.Progress("Copy", total: .max)
            progress.advance(to: Cardinal(UInt.max / 2 + 1))
            #expect(progress.line(width: 4) == "Copy [==  ] 50%")
            progress.advance(to: Cardinal(UInt.max - 1))
            #expect(progress.line(width: 4) == "Copy [=== ] 99%")
            progress.advance(to: .max)
            #expect(progress.line(width: 4) == "Copy [====] 100%")
            #expect(progress.line(width: 0) == "Copy [] 100%")
            #expect(progress.line(width: 1) == "Copy [=] 100%")
        }

        @Test
        func `a task with nothing to do is complete`() {
            #expect(Console.Progress("Copy", total: 0).line(width: 2) == "Copy [==] 100%")
        }

        @Test
        func `an activity sign goes round its frames`() {
            let activity = Console.Activity("Load")
            #expect(activity.line(at: 0) == "Load |")
            #expect(activity.line(at: 5) == "Load /")
            #expect(activity.line(at: .max) == "Load \\")
            #expect(Console.Activity("Load", frames: []).line(at: 3) == "Load")
        }
    }
}
