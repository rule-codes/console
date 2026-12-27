import Cardinal
import Console
import Testing

@Suite
struct `Console.Wrapping Tests` {

    @Test
    func `words are wrapped and the further lines are indented`() {
        #expect("one two three".wrapped(columns: Cardinal(8), indent: Cardinal(2)) == ["one two", "  three"])
    }

    @Test
    func `a text that fits is returned as it is`() {
        #expect("  one  two ".wrapped(columns: Cardinal(40)) == ["  one  two "])
        #expect("one two ".wrapped(columns: Cardinal(8)) == ["one two "])
    }

    @Test
    func `a word wider than the line is not cut`() {
        #expect("a incomprehensibility b".wrapped(columns: Cardinal(8)) == ["a", "incomprehensibility", "b"])
    }

    @Test
    func `an indent gives way to a word that needs the room`() {
        #expect("ab cdefg".wrapped(columns: Cardinal(6), indent: Cardinal(4)) == ["ab", " cdefg"])
    }

    @Test
    func `the first line is empty when the first word does not fit after what is written`() {
        #expect("word".wrapped(columns: Cardinal(8), after: Cardinal(6), indent: Cardinal(2)) == ["", "  word"])
    }

    @Test
    func `white space at the start of the line stays on the first line`() {
        #expect("  - one two".wrapped(columns: Cardinal(8), indent: Cardinal(4)) == ["  - one", "    two"])
    }

    @Test
    func `a script without spaces breaks between wide characters and not before a full stop`() {
        #expect("日本語の文。".wrapped(columns: Cardinal(6)) == ["日本語", "の文。"])
        #expect("あい。".wrapped(columns: Cardinal(4)) == ["あ", "い。"])
    }

    @Test
    func `wide emoji take two columns each`() {
        #expect("🚀🚀🚀".wrapped(columns: Cardinal(4)) == ["🚀🚀", "🚀"])
    }

    @Test
    func `an opening bracket goes to the next line with what it opens`() {
        #expect("あ「い".wrapped(columns: Cardinal(4)) == ["あ", "「い"])
    }

    @Test
    func `white space before a first word that needs the room gives way to it`() {
        #expect("  abcdefg x".wrapped(columns: Cardinal(8)) == [" abcdefg", "x"])
        #expect("  incomprehensibility".wrapped(columns: Cardinal(8)) == ["incomprehensibility"])
    }

    @Test
    func `the widest line and the largest offset there are do not overflow`() {
        #expect("one two".wrapped(columns: .max, after: .max) == ["one two"])
        #expect("one two".wrapped(columns: Cardinal(8), after: .max) == ["", "one two"])
        #expect("a b".wrapped(columns: Cardinal(UInt.max - 1), after: Cardinal(UInt.max - 1)) == ["", "a b"])
        #expect("one two".wrapped(columns: Cardinal(4), indent: .max) == ["one", " two"])
        #expect("a b".wrapped(columns: .zero) == ["a", "b"])
        #expect("a b".wrapped(columns: .one) == ["a", "b"])
    }
}
