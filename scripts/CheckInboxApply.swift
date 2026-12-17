import Foundation
import SortyModels
import SortyOrganizer

@main
struct CheckInboxApply {
    @MainActor static func main() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: false)
        defer { try? FileManager.default.removeItem(at: root) }
        let source = root.appendingPathComponent("lecture.txt")
        let bytes = Data("sample".utf8)
        try bytes.write(to: source)
        let file = FileItem(path: source.path, name: "lecture.txt", extension: "txt", size: 6)
        var plan = OrganizationPlan(suggestions: [FolderSuggestion(folderName: "Course", files: [file])])
        let encoder = JSONEncoder()
        let decoder = JSONDecoder()
        let legacy = try decoder.decode(OrganizationPlan.self, from: encoder.encode(plan))
        precondition(legacy.inboxProject == nil)
        plan.inboxProject = "Course"
        let organizer = FolderOrganizer()
        organizer.currentPlan = try decoder.decode(OrganizationPlan.self, from: encoder.encode(plan))
        for id in [nil, UUID()] as [UUID?] {
            do {
                try await organizer.apply(at: root, reviewedProjectPlanID: id)
                fatalError("Unconfirmed apply")
            } catch { precondition((error as NSError).domain == "ProjectInbox") }
            let result = try Data(contentsOf: source)
            precondition(result == bytes)
            precondition(!FileManager.default.fileExists(atPath: root.appendingPathComponent("Course").path))
        }
        print("PASS FolderOrganizer.apply")
    }
}
