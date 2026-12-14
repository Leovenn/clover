import Foundation

/// What every account shares with `main`, as links to the same names in ~/.claude:
/// - its skills and CLAUDE.md. Whatever main has, the others get, and an edit shows everywhere
///   at once. An account's own skill or CLAUDE.md wins over main's, and skills/synced, which
///   Claude Code fills for the login, is never shared.
/// - its conversations. Claude Code keeps them in `projects`, so with one folder for every
///   account, `claude -r` in any of them lists them all.
extension AccountStore {
    /// Brings the account's links in line with main.
    public func shareMain(into account: Account) {
        guard !account.isMain else { return }
        shareSkills(into: account)
        shareConversations(of: account)
    }

    /// One link for each of main's skills and its CLAUDE.md, none for what main no longer has.
    private func shareSkills(into account: Account) {
        let fm = FileManager.default
        let mainSkills = mainDir.appending(path: "skills"), skills = account.dir.appending(path: "skills")
        let shared = Set(((try? fm.contentsOfDirectory(atPath: mainSkills.path)) ?? []).filter { name in
            var isDirectory: ObjCBool = false
            return !name.hasPrefix(".") && name != "synced"
                && fm.fileExists(atPath: mainSkills.appending(path: name).path, isDirectory: &isDirectory) && isDirectory.boolValue
        })
        if !shared.isEmpty { try? fm.createDirectory(at: skills, withIntermediateDirectories: true) }
        let own = (try? fm.contentsOfDirectory(atPath: skills.path)) ?? []
        for name in shared.union(own) {
            link(name, from: mainSkills, into: skills, shared: shared.contains(name))
        }
        link("CLAUDE.md", from: mainDir, into: account.dir,
             shared: fm.fileExists(atPath: mainDir.appending(path: "CLAUDE.md").path))
    }

    /// Makes the account's `projects` a link to main's. Conversations the account kept on its
    /// own are moved into main's first, once, while no Claude runs on the account. Where main
    /// already has a file of the same name, main's stays and the account's goes to the Trash;
    /// a project's memory index gets the account's entries added instead.
    func shareConversations(of account: Account) {
        let fm = FileManager.default
        let shared = mainDir.appending(path: "projects"), own = account.dir.appending(path: "projects")
        try? fm.createDirectory(at: shared, withIntermediateDirectories: false)
        guard isFolder(shared) else { return }
        if isFolder(own) {
            guard !account.isRunning else { return }
            merge(own, into: shared)
            if isFolder(own) { try? fm.trashItem(at: own, resultingItemURL: nil) }
        }
        link("projects", from: mainDir, into: account.dir, shared: true)
    }

    /// Moves into `target` what it lacks from `source`, folder by folder, and removes `source`
    /// once it is empty. A file both have stays in both, except a memory index: its entries
    /// point to the memory files moved beside it, so the ones `target` lacks are added to it.
    private func merge(_ source: URL, into target: URL) {
        let fm = FileManager.default
        for name in (try? fm.contentsOfDirectory(atPath: source.path)) ?? [] {
            let from = source.appending(path: name), to = target.appending(path: name)
            if (try? fm.attributesOfItem(atPath: to.path)) == nil {
                try? fm.moveItem(at: from, to: to)
            } else if isFolder(from), isFolder(to) {
                merge(from, into: to)
            } else if name == "MEMORY.md", addMissingLines(of: from, to: to) {
                try? fm.removeItem(at: from)
            }
        }
        rmdir(source.path)
    }

    /// Appends to `target` the lines of `source` it lacks.
    private func addMissingLines(of source: URL, to target: URL) -> Bool {
        guard let new = try? String(contentsOf: source, encoding: .utf8),
              var text = try? String(contentsOf: target, encoding: .utf8) else { return false }
        let have = Set(text.split(separator: "\n"))
        let missing = new.split(separator: "\n").filter { !have.contains($0) }
        guard !missing.isEmpty else { return true }
        if !text.isEmpty, !text.hasSuffix("\n") { text += "\n" }
        text += missing.joined(separator: "\n") + "\n"
        return (try? text.write(to: target, atomically: true, encoding: .utf8)) != nil
    }

    /// Makes `dir/name` a link to `source/name` when shared and nothing is there, and removes
    /// that link when not shared. Anything else at `dir/name` belongs to the account.
    private func link(_ name: String, from source: URL, into dir: URL, shared: Bool) {
        let fm = FileManager.default
        let target = source.appending(path: name).path, item = dir.appending(path: name).path
        if (try? fm.destinationOfSymbolicLink(atPath: item)) == target {
            if !shared { try? fm.removeItem(atPath: item) }
            return
        }
        guard shared, (try? fm.attributesOfItem(atPath: item)) == nil else { return }
        try? fm.createSymbolicLink(atPath: item, withDestinationPath: target)
    }

    /// Whether a folder itself, not a link to one, is at `url`.
    private func isFolder(_ url: URL) -> Bool {
        (try? FileManager.default.attributesOfItem(atPath: url.path))?[.type] as? FileAttributeType == .typeDirectory
    }
}
