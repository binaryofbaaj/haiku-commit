import Foundation

// ---------------------------------------------------------------- syllables

enum Syllables {
    private static let known: [String: Int] = [
        "the": 1, "fire": 1, "hour": 1, "every": 2, "evening": 2, "quiet": 2, "being": 2, "poem": 2, "create": 2,
        "idea": 3, "area": 3, "real": 1, "really": 2, "science": 2, "ui": 2, "io": 2, "api": 3, "css": 3, "html": 4,
        "readme": 2, "config": 2, "cache": 1, "queue": 1, "lyrics": 2, "business": 2, "user": 2, "users": 2,
        "people": 2, "little": 2, "table": 2, "simple": 2, "cycle": 2, "whole": 1, "used": 1, "made": 1, "moved": 1,
    ]

    static func count(_ word: String) -> Int {
        var w = word.lowercased().filter { $0.isLetter }
        if w.isEmpty { return 0 }
        if let k = known[w] { return k }
        if w.count <= 3 { return 1 }
        if w.hasSuffix("es") && !w.hasSuffix("ses") && !w.hasSuffix("ces") && !w.hasSuffix("zes") && !w.hasSuffix("ges") { w.removeLast(2) }
        else if w.hasSuffix("ed") && !w.hasSuffix("ted") && !w.hasSuffix("ded") { w.removeLast(2) }
        else if w.hasSuffix("e") && !w.hasSuffix("le") && !w.hasSuffix("ee") { w.removeLast() }
        var groups = 0, inVowel = false
        for ch in w {
            let vowel = "aeiouy".contains(ch)
            if vowel && !inVowel { groups += 1 }
            inVowel = vowel
        }
        return max(1, groups)
    }

    static func line(_ text: String) -> Int {
        text.split(whereSeparator: { !$0.isLetter && $0 != "'" }).reduce(0) { $0 + count(String($1)) }
    }
}

// ---------------------------------------------------------------- the day's commits, as words and a mood

enum Mood: String { case fix, grow, prune, reshape, merge, test, write, release, rest, work }

struct Day {
    var commits: [String]
    var words: [String]        // memorable words from the messages, most used first
    var mood: Mood
    var date: Date

    static let stop: Set<String> = ["the", "and", "for", "with", "from", "into", "that", "this", "when", "then", "than", "but",
        "add", "adds", "added", "fix", "fixes", "fixed", "update", "updates", "updated", "remove", "removed", "removes",
        "change", "changes", "changed", "make", "makes", "made", "use", "uses", "used", "more", "some", "also", "now",
        "feat", "chore", "docs", "refactor", "test", "tests", "wip", "merge", "branch", "pull", "request", "main",
        "master", "into", "via", "new", "old", "not", "all", "its", "it's", "was", "are", "has", "have", "bump", "version",
        "minor", "small", "tweak", "tweaks", "stuff", "things", "issue", "file", "files", "code", "better", "first",
        "initial", "commit", "again", "just", "after", "before", "about", "over", "only", "each", "other", "them", "they",
        // common verbs and adjectives, so the haiku gets the day's nouns
        "grow", "grows", "check", "checks", "run", "runs", "show", "shows", "keep", "keeps", "let", "lets", "get", "gets",
        "set", "sets", "put", "puts", "take", "takes", "give", "gives", "find", "finds", "look", "looks", "work", "works",
        "play", "plays", "start", "starts", "stop", "stops", "read", "reads", "write", "writes", "open", "opens", "close",
        "move", "moves", "build", "builds", "handle", "handles", "support", "allow", "allows", "need", "needs", "want",
        "try", "call", "calls", "return", "returns", "parse", "draw", "draws", "render", "renders", "fall", "falls", "land",
        "lands", "like", "real", "big", "own", "same", "every", "where", "what", "which", "while", "there", "here", "out",
        "can", "will", "should", "would", "could", "your", "you", "our", "one", "two", "lot", "way", "too", "very", "much",
        "many", "less", "most", "least", "turn", "turns", "become", "becomes", "say", "says", "see", "sees", "come", "comes",
        "goes", "go", "publish", "tonight", "today", "yesterday", "done", "does", "did", "got", "let's", "still", "even", "back", "down", "off", "across", "through"]

    init(commits: [String], date: Date) {
        self.commits = commits; self.date = date
        var counts: [String: Int] = [:]
        var tally: [Mood: Int] = [:]
        for message in commits {
            let lower = message.lowercased()
            func has(_ any: [String]) -> Bool { any.contains { lower.hasPrefix($0) || lower.contains(" " + $0) } }
            if has(["release", "tag v", "v1.", "v2.", "ship", "publish", "launch"]) { tally[.release, default: 0] += 1 }
            else if has(["merge"]) { tally[.merge, default: 0] += 1 }
            else if has(["fix", "bug", "patch", "repair", "crash", "broken"]) { tally[.fix, default: 0] += 1 }
            else if has(["remove", "delete", "drop", "clean", "prune"]) { tally[.prune, default: 0] += 1 }
            else if has(["refactor", "rename", "move", "restructure", "simplify", "rewrite"]) { tally[.reshape, default: 0] += 1 }
            else if has(["test", "spec", "check"]) { tally[.test, default: 0] += 1 }
            else if has(["doc", "readme", "comment", "write"]) { tally[.write, default: 0] += 1 }
            else if has(["add", "feat", "new", "create", "implement", "introduce", "support"]) { tally[.grow, default: 0] += 1 }
            else { tally[.work, default: 0] += 1 }
            for raw in message.split(whereSeparator: { !$0.isLetter }) {
                let w = raw.lowercased()
                guard w.count >= 3, w.count <= 11, !Day.stop.contains(w), w.contains(where: { "aeiouy".contains($0) }),
                      !w.hasSuffix("ing"), !w.hasSuffix("ed"), !w.hasSuffix("ly") else { continue } // keep the nouns
                counts[w, default: 0] += 1
            }
        }
        for (w, n) in counts where w.hasSuffix("s") && counts[String(w.dropLast())] != nil { // lyric + lyrics
            counts[String(w.dropLast()), default: 0] += n; counts[w] = nil
        }
        words = counts.sorted { $0.value != $1.value ? $0.value > $1.value : $0.key < $1.key }.map(\.key)
        mood = commits.isEmpty ? .rest : tally.max { $0.value < $1.value || ($0.value == $1.value && $0.key.rawValue > $1.key.rawValue) }!.key
    }
}

// ---------------------------------------------------------------- composing

enum Season: String { case spring, summer, autumn, winter
    init(_ date: Date) {
        switch Calendar.current.component(.month, from: date) {
        case 3...5: self = .spring
        case 6...8: self = .summer
        case 9...11: self = .autumn
        default: self = .winter
        }
    }
}

struct Poem { var lines: [String]; var mood: Mood; var season: Season }

enum Composer {
    // {w} is a word from the day's commits. Lines are kept only when they come out at exactly 5 or 7 syllables.
    static let openings: [Season: [String]] = [
        .spring: ["plum blossoms open", "spring rain on the {w}", "the {w} in bloom", "a warm wind at dusk", "first swallows return",
                  "{w} in spring light", "under the cherry"],
        .summer: ["cicadas singing", "summer night, the {w}", "a slow summer {w}", "heat on the window", "the {w} at noon",
                  "long day, short shadows"],
        .autumn: ["red maple leaves fall", "autumn wind, the {w}", "the {w} at dusk", "a crow on the wire", "cold tea, early dark",
                  "{w} in the mist"],
        .winter: ["first snow on the roof", "winter night, the {w}", "the {w} in frost", "a candle burning", "snow on the {w}",
                  "short day, long shadows"],
    ]

    static let middles: [Mood: [String]] = [
        .fix: ["I mend the broken {w}", "the rain washes out the bug", "one stubborn {w} gives way", "patching the {w} by lamplight",
               "the crack in the {w} heals"],
        .grow: ["a new {w} takes root", "something small begins to grow", "the {w} puts out new shoots", "I plant the {w} by hand",
                "green buds along the {w}"],
        .prune: ["the old {w} falls away", "I cut back the tangled {w}", "less is left, and it is light", "leaves of {w} on the ground"],
        .reshape: ["the wind rearranges {w}", "I fold the {w} once more", "the same {w}, a new shape", "moving stones in the {w}"],
        .merge: ["two rivers become the {w}", "the branches meet in the {w}", "the streams join, the {w} is whole"],
        .test: ["I knock on every {w}", "the {w} holds when I lean", "stones tested in the stream"],
        .write: ["ink settles on the {w}", "I write the {w} down slowly", "a note for the next reader"],
        .release: ["the {w} sails into the world", "I let the {w} go at last", "the moon lifts the {w} high"],
        .work: ["the {w} hums under my hands", "quiet keys and the {w}", "I turn the {w} again"],
        .rest: ["the keyboard sleeps in the dark", "I let the code rest a while", "no commits, only the wind",
                "the branches wait for morning", "I read a book by the lamp", "the {w} keeps its own time",
                "a whole day without a push", "even the {w} needs rest"],
    ]

    static let closings: [String] = ["the screen glows softly", "and the build turns green", "tea gone cold again", "the moon on the desk",
                                     "{n} commits, then sleep", "still, the {w} hums", "one more, then to bed", "a cat on the keys",
                                     "the lamp, the long night", "I close the laptop"]

    static let numbers = ["no", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve"]

    private static func fill(_ templates: [String], target: Int, words: inout [String], n: Int, keen: Double, rng: inout Seeded) -> String? {
        var candidates: [String] = []
        let pool = Array(words.prefix(12))
        for t in templates {
            var t = t.replacingOccurrences(of: "{n}", with: n < numbers.count ? numbers[n] : "many")
            if t.contains("{w}") {
                for w in pool {
                    var t = t
                    if w.hasSuffix("s") && !w.hasSuffix("ss") { // plural: "the lanterns hum"
                        for (one, many) in [("{w} hums", "{w} hum"), ("{w} gives", "{w} give"), ("{w} holds", "{w} hold"),
                                            ("{w} sails", "{w} sail"), ("{w} takes", "{w} take"), ("{w} puts", "{w} put"),
                                            ("{w} needs", "{w} need"), ("{w} keeps", "{w} keep"), ("{w} heals", "{w} heal"),
                                            ("{w} falls", "{w} fall"), ("{w}, a new", "{w}, new"), ("{w} is whole", "{w} are whole")] {
                            t = t.replacingOccurrences(of: one, with: many)
                        }
                    }
                    let line = t.replacingOccurrences(of: "{w}", with: w)
                    if Syllables.line(line) == target { candidates.append(line) }
                }
            } else {
                t = t.replacingOccurrences(of: "{w}", with: "")
                if Syllables.line(t) == target { candidates.append(t) }
            }
        }
        // Usually prefer lines with the day's own words; each word is used once.
        let own = candidates.filter { line in pool.contains { line.contains($0) } }
        let from = own.isEmpty || rng.next() > keen ? candidates : own
        guard !from.isEmpty else { return nil }
        let line = from[Int(rng.next() * Double(from.count))]
        if words.count > 1 { words.removeAll { line.contains($0) } }
        return line
    }

    static func compose(_ day: Day, seed: UInt64) -> Poem {
        var rng = Seeded(seed)
        let season = Season(day.date)
        let quiet = ["silence", "stillness", "moonlight", "teacup", "garden", "river", "candle", "window"]
        let k = Int(rng.next() * Double(quiet.count))
        var words = day.words.isEmpty ? [quiet[k], quiet[(k + 3) % quiet.count], quiet[(k + 5) % quiet.count]] : day.words
        let keen = day.commits.isEmpty ? 0.35 : 0.8
        let n = day.commits.count
        let first = fill(openings[season]!, target: 5, words: &words, n: n, keen: keen, rng: &rng) ?? "the evening comes"
        let middle = fill(middles[day.mood]!, target: 7, words: &words, n: n, keen: keen, rng: &rng)
            ?? fill(middles[.work]!, target: 7, words: &words, n: n, keen: keen, rng: &rng) ?? "the keys keep their quiet time"
        var last = fill(closings, target: 5, words: &words, n: n, keen: keen, rng: &rng) ?? "the screen glows softly"
        return Poem(lines: [first, middle, last], mood: day.mood, season: season)
    }
}

struct Seeded {
    var state: UInt64
    init(_ seed: UInt64) { state = seed &+ 0x9E3779B97F4A7C15 }
    mutating func next() -> Double {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        var z = state
        z = (z ^ (z >> 33)) &* 0xff51afd7ed558ccd
        z = (z ^ (z >> 33)) &* 0xc4ceb9fe1a85ec53
        return Double((z ^ (z >> 33)) >> 11) / Double(1 << 53)
    }
}
