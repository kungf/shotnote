import Foundation
import GRDB

/// 基于 GRDB 的 Note 持久化与全文检索（FTS5）
final class GRDBNoteRepository: NoteRepository {
    private let dbQueue: DatabaseQueue

    init(dbQueue: DatabaseQueue) {
        self.dbQueue = dbQueue
    }

    func fetchNotes() -> [Note] {
        (try? dbQueue.read { db in
            let records = try NoteRecord
                .order(NoteRecord.Columns.updatedAt.desc)
                .fetchAll(db)
            let tagMap = try fetchTagsByNote(db: db, noteIds: records.map { $0.id })
            return records.map { $0.toModel(tags: tagMap[$0.id] ?? []) }
        }) ?? []
    }

    func searchNotes(keyword: String) -> [Note] {
        let trimmed = keyword.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.isEmpty == false else { return fetchNotes() }

        // 目前暂时关闭 FTS5 表（notes_fts），只使用普通 LIKE 查询，避免由于虚拟表不存在导致的写入/查询失败。
        return (try? dbQueue.read { db in
            let pattern = "%\(trimmed)%"
            let records = try NoteRecord
                .filter(sql: """
                    title LIKE ? OR content LIKE ? OR command LIKE ? OR category LIKE ?
                """, arguments: [pattern, pattern, pattern, pattern])
                .order(NoteRecord.Columns.updatedAt.desc)
                .fetchAll(db)
            let tagMap = try fetchTagsByNote(db: db, noteIds: records.map { $0.id })
            return records.map { $0.toModel(tags: tagMap[$0.id] ?? []) }
        }) ?? []
    }

    func create(note: Note) {
        do {
            try dbQueue.write { db in
                let record = NoteRecord(note: note)
                try record.insert(db)
                try syncTags(noteId: note.id, tags: note.tags, db: db)
                // FTS 索引暂时关闭，避免 notes_fts 虚拟表不存在导致写入失败。
                // try upsertFTS(note: note, db: db)
            }
        } catch {
            print("Failed to create note: \(error)")
        }
    }

    func update(note: Note) {
        do {
            try dbQueue.write { db in
                var record = NoteRecord(note: note)
                try record.update(db)
                try syncTags(noteId: note.id, tags: note.tags, db: db)
                // FTS 索引暂时关闭
                // try upsertFTS(note: note, db: db)
            }
        } catch {
            print("Failed to update note: \(error)")
        }
    }

    func delete(note: Note) {
        do {
            try dbQueue.write { db in
                // FTS 索引暂时关闭
                // try deleteFTS(noteId: note.id, db: db)
                _ = try NoteRecord.deleteOne(db, key: note.id)
            }
        } catch {
            print("Failed to delete note: \(error)")
        }
    }
}

// MARK: - Helpers
private extension GRDBNoteRepository {
    func fetchTagsByNote(db: Database, noteIds: [UUID]) throws -> [UUID: [Tag]] {
        guard noteIds.isEmpty == false else { return [:] }
        let tagRecords = try TagRecord.fetchAll(db)
        let tagsById = Dictionary(uniqueKeysWithValues: tagRecords.map { ($0.id, $0.toModel()) })

        let links = try NoteTagRecord
            .filter(noteIds.contains(NoteTagRecord.Columns.noteId))
            .fetchAll(db)

        var map: [UUID: [Tag]] = [:]
        for link in links {
            guard let tag = tagsById[link.tagId] else { continue }
            map[link.noteId, default: []].append(tag)
        }
        return map
    }

    func syncTags(noteId: UUID, tags: [Tag], db: Database) throws {
        try NoteTagRecord
            .filter(NoteTagRecord.Columns.noteId == noteId)
            .deleteAll(db)

        for tag in tags {
            let tagId = try ensureTagId(name: tag.name, db: db)
            let link = NoteTagRecord(noteId: noteId, tagId: tagId)
            try link.insert(db)
        }
    }

    func ensureTagId(name: String, db: Database) throws -> UUID {
        if let existing = try TagRecord.filter(TagRecord.Columns.name == name).fetchOne(db) {
            return existing.id
        }
        let tag = TagRecord(id: UUID(), name: name)
        try tag.insert(db)
        return tag.id
    }

    func upsertFTS(note: Note, db: Database) throws {
        let tagsText = note.tags.map(\.name).joined(separator: " ")
        try db.execute(
            sql: "DELETE FROM notes_fts WHERE id = ?",
            arguments: [note.id.uuidString]
        )
        try db.execute(
            sql: """
            INSERT INTO notes_fts (id, title, content, command, category, tags)
            VALUES (?, ?, ?, ?, ?, ?)
            """,
            arguments: [
                note.id.uuidString,
                note.title ?? "",
                note.content,
                note.command ?? "",
                note.category ?? "",
                tagsText
            ]
        )
    }

    func deleteFTS(noteId: UUID, db: Database) throws {
        try db.execute(sql: "DELETE FROM notes_fts WHERE id = ?", arguments: [noteId.uuidString])
    }
}

// MARK: - Records
private struct NoteRecord: Codable, FetchableRecord, PersistableRecord {
    static let databaseTableName = "notes"

    var id: UUID
    var title: String?
    var content: String
    var command: String?
    var category: String?
    var createdAt: Date
    var updatedAt: Date
    var lastAccessedAt: Date
    var captureId: UUID?
    var entities: Data?

    enum Columns {
        static let id = Column(CodingKeys.id)
        static let title = Column(CodingKeys.title)
        static let content = Column(CodingKeys.content)
        static let command = Column(CodingKeys.command)
        static let category = Column(CodingKeys.category)
        static let createdAt = Column(CodingKeys.createdAt)
        static let updatedAt = Column(CodingKeys.updatedAt)
        static let lastAccessedAt = Column(CodingKeys.lastAccessedAt)
    }

    init(note: Note) {
        self.id = note.id
        self.title = note.title
        self.content = note.content
        self.command = note.command
        self.category = note.category
        self.createdAt = note.createdAt
        self.updatedAt = note.updatedAt
        self.lastAccessedAt = note.lastAccessedAt
        self.captureId = note.captureId
        self.entities = try? JSONEncoder().encode(note.entities)
    }

    func toModel(tags: [Tag]) -> Note {
        let decodedEntities: NoteEntities
        if let entities, let decoded = try? JSONDecoder().decode(NoteEntities.self, from: entities) {
            decodedEntities = decoded
        } else {
            decodedEntities = .empty
        }

        return Note(
            id: id,
            title: title,
            content: content,
            command: command,
            tags: tags,
            category: category,
            createdAt: createdAt,
            updatedAt: updatedAt,
            lastAccessedAt: lastAccessedAt,
            captureId: captureId,
            entities: decodedEntities
        )
    }
}

private struct TagRecord: Codable, FetchableRecord, PersistableRecord {
    static let databaseTableName = "tags"

    var id: UUID
    var name: String

    enum Columns {
        static let id = Column(CodingKeys.id)
        static let name = Column(CodingKeys.name)
    }

    func toModel() -> Tag {
        Tag(id: id, name: name)
    }
}

private struct NoteTagRecord: Codable, FetchableRecord, PersistableRecord {
    static let databaseTableName = "noteTags"

    var noteId: UUID
    var tagId: UUID

    enum Columns {
        static let noteId = Column(CodingKeys.noteId)
        static let tagId = Column(CodingKeys.tagId)
    }
}

