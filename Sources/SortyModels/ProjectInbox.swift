// Project Inbox modifications © 2026 TheaXin, GPL-3.0
import Foundation

public struct ProjectInbox: Codable, Equatable, Sendable {
    public static let key = "projectInbox.v1"
    @TaskLocal public static var selected: ProjectInbox?

    public var name = ""
    public var rules = ""
    public var folder = ""
    public var enabled = false
    public var expires = Date().addingTimeInterval(7 * 86400)

    public init() {}

    public static func load(_ data: Data) -> Self {
        (try? JSONDecoder().decode(Self.self, from: data)) ?? Self()
    }

    public func active(in directory: URL, now: Date = Date()) -> Bool {
        enabled && now < expires && folder == directory.standardizedFileURL.path &&
            !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
            !rules.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    public func prompt(_ ordinary: String) -> String {
        ordinary + "\nProject: \(name)\nSuggest relative destinations for matching files only. Leave unrelated files in place.\n" + rules
    }

    public static func authorize(project: String?, planID: UUID, reviewedID: UUID?) throws {
        if project != nil && reviewedID != planID {
            throw NSError(domain: "ProjectInbox", code: 1, userInfo: [
                NSLocalizedDescriptionKey: "请在预览中确认项目清单后再应用。"
            ])
        }
    }
}
