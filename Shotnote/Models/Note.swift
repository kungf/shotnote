import Foundation

struct Note: Identifiable, Hashable, Codable {
    let id: UUID
    var title: String?
    var content: String
    var command: String?
    var tags: [Tag]
    var category: String?
    var createdAt: Date
    var updatedAt: Date
    var lastAccessedAt: Date
    var captureId: UUID?
    var entities: NoteEntities

    init(
        id: UUID = UUID(),
        title: String? = nil,
        content: String,
        command: String? = nil,
        tags: [Tag] = [],
        category: String? = nil,
        createdAt: Date = .now,
        updatedAt: Date = .now,
        lastAccessedAt: Date = .now,
        captureId: UUID? = nil,
        entities: NoteEntities = .empty
    ) {
        self.id = id
        self.title = title
        self.content = content
        self.command = command
        self.tags = tags
        self.category = category
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.lastAccessedAt = lastAccessedAt
        self.captureId = captureId
        self.entities = entities
    }
}

struct NoteEntities: Hashable, Codable {
    var urls: [URL]
    var datetimes: [Date]
    var location: String?
    var commands: [String]

    static let empty = NoteEntities(urls: [], datetimes: [], location: nil, commands: [])
}

