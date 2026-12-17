// Run the same binary twice to exercise persistence across process exits.
import Foundation

@main
struct CheckProjectInbox {
    static func main() throws {
        let root = URL(fileURLWithPath: CommandLine.arguments[1])
        let suite = "SortyInboxTest." + root.lastPathComponent
        let store = UserDefaults(suiteName: suite)!
        let file = root.appendingPathComponent("lecture.txt")
        let deadline = Date(timeIntervalSince1970: 2_000_000_000)
        if CommandLine.arguments[2] == "save" {
            try Data("lecture".utf8).write(to: file, options: .withoutOverwriting)
            var p = ProjectInbox()
            p.name = "Course"
            p.folder = root.standardizedFileURL.path
            p.rules = "lecture -> Course/Notes"
            p.expires = deadline
            precondition(!p.active(in: root, now: deadline - 1))
            p.enabled = true
            store.set(try JSONEncoder().encode(p), forKey: ProjectInbox.key)
            precondition(store.synchronize())
            return
        }
        defer { store.removePersistentDomain(forName: suite) }
        let p = ProjectInbox.load(store.data(forKey: ProjectInbox.key)!)
        precondition(p.active(in: root, now: deadline - 1))
        precondition(p.prompt("base").contains("Course/Notes"))
        precondition(!p.active(in: root, now: deadline))
        precondition(!p.active(in: root, now: deadline + 1))
        precondition(!p.active(in: root.deletingLastPathComponent(), now: deadline - 1))
        precondition(!ProjectInbox.load(Data()).enabled)
        let id = UUID()
        for review in [nil, UUID()] as [UUID?] {
            do {
                try ProjectInbox.authorize(project: p.name, planID: id, reviewedID: review)
                try FileManager.default.moveItem(at: file, to: root.appendingPathComponent("moved"))
                fatalError("Unconfirmed move")
            } catch { precondition((error as NSError).domain == "ProjectInbox") }
        }
        let bytes = try Data(contentsOf: file)
        precondition(bytes == Data("lecture".utf8))
        try ProjectInbox.authorize(project: p.name, planID: id, reviewedID: id)
        try ProjectInbox.authorize(project: nil, planID: id, reviewedID: nil)
        print("PASS")
    }
}
