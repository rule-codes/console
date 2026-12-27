import Cardinal
import Console
import Testing

@Suite struct `Console.Ambiguous Tests` {
    static let texts = [
        "", "plain", "漢字かな", "e\u{0301}\u{0323}a", "🇳🇱🇯🇵", "👩‍👩‍👧‍👦 family", "한국어", "αβγ", "น้ำ", "a漢b字c", "ﾊﾝｶｸ",
    ]
}

extension `Console.Ambiguous Tests` {

    @Test
    func `wide and fullwidth characters take two columns and the others one`() {
        #expect(Character("a").columns() == 1)
        #expect(Character("漢").columns() == 2)
        #expect(Character("Ａ").columns() == 2)
        #expect(Character("\u{3000}").columns() == 2)
        #expect(Character("ｱ").columns() == 1)
        #expect(Character("한").columns() == 2)
        #expect(Character("ب").columns() == 1)
        #expect(Character("\u{1112}\u{1161}\u{11AB}").columns() == 2)
    }

    @Test
    func `an ambiguous character takes one column unless the caller says two`() {
        #expect(Character("α").columns() == 1)
        #expect(Character("α").columns(ambiguous: .wide) == 2)
        #expect("α─a".columns(ambiguous: .wide) == 5)
        #expect(Character("a").columns(ambiguous: .wide) == 1)
    }

    @Test
    func `a combining mark and a control take no column`() {
        #expect(Character("e\u{0301}\u{0323}").columns() == 1)
        #expect(Character("e\u{0301}").columns(ambiguous: .wide) == 1)
        #expect(Character("か\u{3099}").columns() == 2)
        #expect(Character("\u{0301}").columns() == 0)
        #expect(Character("\t").columns() == 0)
        #expect(Character("\u{1B}").columns() == 0)
        #expect(Character("\r\n").columns() == 0)
        #expect(Character("\u{200B}").columns() == 0)
    }

    @Test
    func `an emoji sequence takes two columns`() {
        #expect(Character("😀").columns() == 2)
        #expect(Character("🇳🇱").columns() == 2)
        #expect(Character("👩‍👩‍👧‍👦").columns() == 2)
        #expect(Character("👍🏽").columns() == 2)
        #expect(Character("☝🏽").columns() == 2)
        #expect(Character("❤\u{FE0F}").columns() == 2)
        #expect(Character("❤\u{200D}🔥").columns() == 2)
        #expect(Character("1\u{FE0F}\u{20E3}").columns() == 2)
        #expect(Character("🏴󠁧󠁢󠁷󠁬󠁳󠁿").columns() == 2)
    }

    @Test
    func `a string takes the columns of its characters`() {
        #expect("".columns() == 0)
        #expect("a漢b字c".columns() == 7)
        #expect("น้ำ".columns() == 2)
        #expect("👩‍👩‍👧‍👦 family".columns() == 9)
    }

    @Test
    func `a string is cut before the character that does not fit`() {
        #expect("a漢b字c".prefix(columns: 4) == "a漢b")
        #expect("a漢b字c".prefix(columns: 2) == "a")
        #expect("👩‍👩‍👧‍👦x".prefix(columns: 1).isEmpty)
        #expect("👩‍👩‍👧‍👦x".prefix(columns: 2) == "👩‍👩‍👧‍👦")
        #expect("e\u{0301}\u{0323}x".prefix(columns: 1) == "e\u{0301}\u{0323}")
        #expect("αβγ".prefix(columns: 4, ambiguous: .wide) == "αβ")
    }

    @Test
    func `a string is padded with spaces to the columns asked`() {
        #expect("漢".padded(columns: 4) == "漢  ")
        #expect("α".padded(columns: 3, ambiguous: .wide) == "α ")
        #expect("漢字".padded(columns: 3) == "漢字")
    }
}

extension `Console.Ambiguous Tests` {

    @Test(arguments: `Console.Ambiguous Tests`.texts, Console.Ambiguous.allCases)
    func `cut and padded, every text has exactly the columns asked`(text: String, ambiguous: Console.Ambiguous) {
        for count in 0..<UInt(20) {
            let limit = Cardinal(count)
            let cut = text.prefix(columns: limit, ambiguous: ambiguous)
            #expect(text.hasPrefix(cut))
            #expect(cut.columns(ambiguous: ambiguous) <= limit)
            #expect(cut.padded(columns: limit, ambiguous: ambiguous).columns(ambiguous: ambiguous) == limit)
        }
    }
}
