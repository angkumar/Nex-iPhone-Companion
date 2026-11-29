import Foundation

/// A small, deterministic cleanup pass for dictated text.
///
/// Voice input arrives with filler words, stray commas and inconsistent casing.
/// This type removes *only* standalone filler words and tidies spacing and end
/// punctuation. Numbers, dates, times, names and every other word are preserved
/// exactly as recognised — nothing is reformatted, reordered or replaced.
///
/// Matching is deliberately **case-sensitive**: lower-case fillers are removed,
/// and only the unambiguous sentence-initial capitals (Um, Uh, Hmm, Mmm, Mhm).
/// That keeps acronyms and units intact — "the ER", "Call Er", "5 mm" and
/// "MM/DD" all survive.
enum TranscriptCleaner {
    /// Filler words only when they stand alone. The lookarounds keep hyphenated
    /// words such as "uh-oh" intact, and the word boundaries stop the pattern
    /// from touching real words that merely contain the same letters. Lower-case
    /// `er` is a filler; capitalised `Er`/`ER` is not. Three or more m's are a
    /// filler; two are the millimetre unit and are left alone. Fillers inside
    /// quotation marks are reported speech, so they are preserved too, as are
    /// the "um" in an email address or domain such as "um@example.com"
    /// or "um.com".
    private static let fillerLeft = "\"'“”@/."
    private static let fillerRight = "\"'“”@/:=#%_+"
    private static let fillerPattern =
        "(?:,\\s*)?(?<![\\w\\-" + fillerLeft + "])"
        + "(?:um+|uh+|er+m*|hm+|mhm+|Um+|Uh+|Hmm+|Mhm+|Mm{2,}|m{3,})"
        + "(?![\\w\\-" + fillerRight + "])(?!\\.\\w)\\s*,?\\s*"

    static func clean(_ raw: String) -> String {
        var text = raw
            .replacingOccurrences(of: "\u{2019}", with: "'")
            .replacingOccurrences(of: "\u{2018}", with: "'")
            .replacingOccurrences(of: "\n", with: " ")
            .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
        text = removingFillers(from: text)
        return repairingPunctuation(in: text)
    }

    private static func removingFillers(from text: String) -> String {
        guard let expression = try? NSRegularExpression(pattern: fillerPattern) else { return text }
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        var result = expression.stringByReplacingMatches(in: text, range: range, withTemplate: " ")
        // A removed filler can leave a doubled comma or a comma with nothing
        // before it; both are safe to collapse without touching any word.
        result = result.replacingOccurrences(of: "(?:,\\s*){2,}", with: ", ", options: .regularExpression)
        result = result.replacingOccurrences(of: "\\s+,", with: ",", options: .regularExpression)
        result = result.replacingOccurrences(of: "\\s{2,}", with: " ", options: .regularExpression)
        return result.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func repairingPunctuation(in text: String) -> String {
        var result = text
            .replacingOccurrences(of: "\\s+([,.;:!?])", with: "$1", options: .regularExpression)
            .replacingOccurrences(of: ",{2,}", with: ",", options: .regularExpression)
            // Space after a comma or semicolon, unless it separates digits
            // ("5,000" and "3.30" must survive untouched).
            .replacingOccurrences(of: "([,;])(?=[^\\s\\d])", with: "$1 ", options: .regularExpression)
            .replacingOccurrences(of: "\\s{2,}", with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        while let first = result.first, [",", ";", ":", ".", "!", "?"].contains(first) {
            result.removeFirst()
            result = result.trimmingCharacters(in: .whitespaces)
        }
        while let last = result.last, [",", ";", ":"].contains(last) {
            result.removeLast()
            result = result.trimmingCharacters(in: .whitespaces)
        }
        guard result.contains(where: \.isLetter) else { return result }
        if let first = result.first, first.isLowercase {
            result = first.uppercased() + result.dropFirst()
        }
        if let last = result.last, !".!?".contains(last) {
            result.append(".")
        }
        return result
    }
}
