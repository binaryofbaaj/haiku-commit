import Foundation

// ---------------------------------------------------------------- git

private func git(_ dir: String, _ args: [String]) -> String? {
    let p = Process()
    guard let gitPath = Console.find("git") else { return nil }
    p.executableURL = URL(fileURLWithPath: gitPath)
    p.arguments = ["-C", dir] + args
    let out = Pipe()
    p.standardOutput = out
    p.standardError = Pipe()
    do { try p.run() } catch { return nil }
    let data = out.fileHandleForReading.readDataToEndOfFile()
    p.waitUntilExit()
    return p.terminationStatus == 0 ? String(decoding: data, as: UTF8.self) : nil
}

private func isRepo(_ dir: String) -> Bool { git(dir, ["rev-parse", "--is-inside-work-tree"])?.hasPrefix("true") == true }

// Your commit subjects on one day, from one repository or every repository in a folder.
private func commits(on day: Date, in dirs: [String], everyone: Bool) -> [String] {
    let cal = Calendar.current
    let start = cal.startOfDay(for: day), end = cal.date(byAdding: .day, value: 1, to: start)!
    let f = ISO8601DateFormatter()
    var out: [String] = []
    for dir in dirs {
        var args = ["log", "--all", "--no-merges", "--since=\(f.string(from: start))", "--until=\(f.string(from: end))", "--format=%s"]
        if !everyone, let me = git(dir, ["config", "user.email"])?.trimmingCharacters(in: .whitespacesAndNewlines), !me.isEmpty {
            args.append("--author=\(me)")
        }
        out += (git(dir, args) ?? "").split(separator: "\n").map(String.init)
    }
    return out
}

private func repositories(under folder: String) -> [String] {
    let fm = FileManager.default
    guard let items = try? fm.contentsOfDirectory(atPath: folder) else { return [] }
    return items.map { (folder as NSString).appendingPathComponent($0) }
        .filter { fm.fileExists(atPath: ($0 as NSString).appendingPathComponent(".git")) }
}

// ---------------------------------------------------------------- output

private func longDate(_ d: Date) -> String {
    let f = DateFormatter(); f.locale = Locale(identifier: "en_GB"); f.dateFormat = "EEEE d MMMM yyyy"; return f.string(from: d)
}

private func card(_ poem: Poem, picture: Canvas, day: Day, color: Bool) -> String {
    var lines = [picture.render(color: color), ""]
    let tint: [Mood: UInt8] = [.fix: 110, .grow: 218, .prune: 173, .reshape: 151, .merge: 116, .test: 187, .write: 252,
                               .release: 229, .work: 223, .rest: 146]
    for l in poem.lines { lines.append("    " + (color ? "\u{1b}[38;5;\(tint[poem.mood]!)m" : "") + l + (color ? "\u{1b}[0m" : "")) }
    let n = day.commits.count
    let sig = "        — \(n == 0 ? "a day of rest" : "\(n) commit\(n == 1 ? "" : "s")"), \(longDate(day.date))"
    lines.append(color ? "\u{1b}[38;5;240m" + sig + "\u{1b}[0m" : sig)
    return lines.joined(separator: "\n")
}

private func journalEntry(_ poem: Poem, picture: Canvas, day: Day) -> String {
    let n = day.commits.count
    return """
    ## \(longDate(day.date))

    ```
    \(picture.render(color: false))
    ```

    > \(poem.lines[0])<br>
    > \(poem.lines[1])<br>
    > \(poem.lines[2])

    <sub>\(n == 0 ? "a day of rest" : "\(n) commit\(n == 1 ? "" : "s")") · \(poem.mood.rawValue) · \(poem.season.rawValue)</sub>


    """
}

// A job that writes the day's haiku into the journal every evening:
// a launchd agent on a Mac, a Task Scheduler task on Windows.
private func schedule(at time: String, journal: String, folder: String?) throws {
    let parts = time.split(separator: ":").compactMap { Int($0) }
    guard parts.count == 2, (0..<24).contains(parts[0]), (0..<60).contains(parts[1]) else { throw NSError(domain: "time", code: 1) }
    let exe = URL(fileURLWithPath: CommandLine.arguments[0]).resolvingSymlinksInPath().path
    let program = [exe, "--journal", journal] + (folder.map { ["--all", $0] } ?? [])
    let cwd = FileManager.default.currentDirectoryPath
    #if os(Windows)
    // A small .cmd that starts in the right folder; Task Scheduler runs it daily.
    let quoted = program.map { "\"\($0)\"" }.joined(separator: " ")
    let script = "@echo off\r\ncd /d \"\(cwd)\"\r\n\(quoted)\r\n"
    try FileManager.default.createDirectory(at: taskScript.deletingLastPathComponent(), withIntermediateDirectories: true)
    try script.write(to: taskScript, atomically: true, encoding: .utf8)
    let hhmm = String(format: "%02d:%02d", parts[0], parts[1])
    guard shell(schtasks, ["/Create", "/F", "/SC", "DAILY", "/ST", hhmm, "/TN", taskName, "/TR", "\"\(taskScript.path)\""]) == 0 else {
        throw NSError(domain: "schtasks", code: 2)
    }
    #else
    let plist: [String: Any] = ["Label": "com.haiku-commit.evening", "ProgramArguments": program,
                                "StartCalendarInterval": ["Hour": parts[0], "Minute": parts[1]],
                                "WorkingDirectory": cwd]
    let url = agentURL
    try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0).write(to: url)
    _ = shell("/bin/launchctl", ["unload", url.path]); _ = shell("/bin/launchctl", ["load", url.path])
    #endif
}

private func unschedule() {
    #if os(Windows)
    _ = shell(schtasks, ["/Delete", "/F", "/TN", taskName])
    try? FileManager.default.removeItem(at: taskScript)
    #else
    _ = shell("/bin/launchctl", ["unload", agentURL.path])
    try? FileManager.default.removeItem(at: agentURL)
    #endif
}

#if os(Windows)
private let taskName = "haiku-commit evening"
private var schtasks: String {
    URL(fileURLWithPath: ProcessInfo.processInfo.environment["SystemRoot"] ?? "C:\\Windows").appendingPathComponent("System32\\schtasks.exe").path
}
private var taskScript: URL {
    let base = ProcessInfo.processInfo.environment["LOCALAPPDATA"] ?? NSHomeDirectory()
    return URL(fileURLWithPath: base).appendingPathComponent("haiku-commit").appendingPathComponent("evening.cmd")
}
#else
private var agentURL: URL {
    URL(fileURLWithPath: ProcessInfo.processInfo.environment["HOME"] ?? NSHomeDirectory()).appendingPathComponent("Library/LaunchAgents/com.haiku-commit.evening.plist")
}
#endif

private func shell(_ path: String, _ args: [String]) -> Int32 {
    let p = Process(); p.executableURL = URL(fileURLWithPath: path); p.arguments = args
    p.standardOutput = Pipe(); p.standardError = Pipe()
    guard (try? p.run()) != nil else { return -1 }
    p.waitUntilExit(); return p.terminationStatus
}

// ---------------------------------------------------------------- main

@main struct HaikuCommit {
    static let usage = """
    haiku-commit: today's commits, as a haiku with an ink painting.

      haiku-commit                       This repository, today
      haiku-commit --all ~/Projects      Every repository in a folder
      haiku-commit --date 2026-12-20     Another day
      haiku-commit --everyone            Include other people's commits, not just yours
      haiku-commit --journal haiku.md    Also add the poem to a journal (newest at the bottom)
      haiku-commit --schedule 21:00 --journal ~/haiku.md [--all ~/Projects]
                                         Write the journal entry every evening (launchd on a Mac, Task Scheduler on Windows)
      haiku-commit --unschedule          Stop the evening job
    """

    static func main() {
        Console.setup()
        var args = Array(CommandLine.arguments.dropFirst())
        if args.contains("--help") || args.contains("-h") { print(usage); return }
        if args == ["--unschedule"] {
            unschedule()
            print("The evening haiku is unscheduled."); return
        }
        func take(_ flag: String) -> String? {
            guard let i = args.firstIndex(of: flag) else { return nil }
            guard i + 1 < args.count else { fail("\(flag) needs a value") }
            let v = args[i + 1]; args.removeSubrange(i...i + 1); return v
        }
        let everyone = args.contains("--everyone"); args.removeAll { $0 == "--everyone" }
        let folder = take("--all").map { ($0 as NSString).expandingTildeInPath }
        let journal = take("--journal").map { ($0 as NSString).expandingTildeInPath }
        let when = take("--schedule")
        var day = Date()
        if let d = take("--date") {
            let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"
            guard let parsed = f.date(from: d) else { fail("Use --date YYYY-MM-DD") }
            day = parsed
        }
        guard args.isEmpty else { fail(usage) }

        if let when {
            guard let journal else { fail("--schedule needs --journal PATH, the file to write to") }
            do { try schedule(at: when, journal: journal, folder: folder) } catch { fail((error as NSError).domain == "time" ? "Use --schedule HH:MM" : "Couldn't create the scheduled task.") }
            print("Every evening at \(when), the day's haiku goes into \(journal). Undo with: haiku-commit --unschedule")
            return
        }

        let cwd = FileManager.default.currentDirectoryPath
        let dirs = folder.map(repositories(under:)) ?? (isRepo(cwd) ? [cwd] : [])
        if dirs.isEmpty { fail(folder == nil ? "Run this inside a git repository, or use --all FOLDER." : "No git repositories in that folder.") }
        let messages = commits(on: day, in: dirs, everyone: everyone)
        let d = Day(commits: messages, date: day)

        // The same day always gives the same poem.
        var seed: UInt64 = 1469598103934665603
        for b in (longDate(day) + messages.joined(separator: "\n")).utf8 { seed = (seed ^ UInt64(b)) &* 1099511628211 }
        let poem = Composer.compose(d, seed: seed)
        let picture = Ink.paint(poem, width: 46, height: 13, seed: seed)

        let color = Console.stdoutIsTTY && ProcessInfo.processInfo.environment["NO_COLOR"] == nil
            || ProcessInfo.processInfo.environment["FORCE_COLOR"] != nil
        print(card(poem, picture: picture, day: d, color: color))
        if let journal {
            let entry = journalEntry(poem, picture: picture, day: d)
            let url = URL(fileURLWithPath: journal)
            if let existing = try? String(contentsOf: url, encoding: .utf8) {
                if existing.contains("## " + longDate(day)) { print("\n(\(journal) already has today's entry)"); return }
                try? (existing + entry).write(to: url, atomically: true, encoding: .utf8)
            } else {
                try? ("# A haiku journal\n\nOne poem for each day of commits, by haiku-commit.\n\n" + entry).write(to: url, atomically: true, encoding: .utf8)
            }
        }
    }

    static func fail(_ message: String) -> Never {
        FileHandle.standardError.write(Data("haiku-commit: \(message)\n".utf8))
        exit(1)
    }
}
