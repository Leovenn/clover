import Foundation

/// What every account shares with `main`: its skills and its CLAUDE.md, as links to the same
/// names in ~/.claude. Whatever main has, the others get, and an edit shows everywhere at once.
/// Only such links are ever made or removed: an account's own skill or CLAUDE.md wins over
/// main's, and skills/synced, which Claude Code fills for the login, is never shared.
extension AccountStore {
    /// Brings the account's links in line with main: one for each of main's skills and its
    /// CLAUDE.md, none for what main no longer has.
    public func shareMain(into account: Account) {
        guard !account.isMain else { return }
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
}
