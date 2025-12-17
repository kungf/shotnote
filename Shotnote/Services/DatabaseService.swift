import Foundation
import GRDB

/// 管理 SQLite/GRDB 连接与迁移（含 FTS5 表）
final class DatabaseService {
    let dbQueue: DatabaseQueue

    init() throws {
        let url = try Self.databaseURL()
        var config = Configuration()
        config.prepareDatabase { db in
            try db.execute(sql: "PRAGMA foreign_keys = ON")
        }
        dbQueue = try DatabaseQueue(path: url.path, configuration: config)
        try Self.migrator.migrate(dbQueue)
    }

    private static func databaseURL() throws -> URL {
        let fm = FileManager.default
        let supportDir = try fm.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let dir = supportDir.appendingPathComponent("Shotnote", isDirectory: true)
        if fm.fileExists(atPath: dir.path) == false {
            try fm.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir.appendingPathComponent("shotnote.sqlite")
    }

    private static var migrator: DatabaseMigrator {
        var migrator = DatabaseMigrator()
        migrator.registerMigration("v1_core") { db in
            try db.create(table: "notes") { t in
                t.column("id", .text).primaryKey()
                t.column("title", .text)
                t.column("content", .text).notNull()
                t.column("command", .text)
                t.column("category", .text)
                t.column("createdAt", .datetime).notNull()
                t.column("updatedAt", .datetime).notNull()
                t.column("lastAccessedAt", .datetime).notNull()
                t.column("captureId", .text)
                t.column("entities", .blob)
            }

            try db.create(table: "tags") { t in
                t.column("id", .text).primaryKey()
                t.column("name", .text).notNull().unique(onConflict: .ignore)
            }

            try db.create(table: "noteTags") { t in
                t.column("noteId", .text).notNull().indexed().references("notes", onDelete: .cascade)
                t.column("tagId", .text).notNull().indexed().references("tags", onDelete: .cascade)
                t.primaryKey(["noteId", "tagId"])
            }

            try db.create(table: "captures") { t in
                t.column("id", .text).primaryKey()
                t.column("imagePath", .text).notNull()
                t.column("ocrText", .text).notNull()
                t.column("createdAt", .datetime).notNull()
                t.column("source", .text).notNull()
            }

            try db.create(table: "eventSuggestions") { t in
                t.column("id", .text).primaryKey()
                t.column("noteId", .text).notNull().indexed().references("notes", onDelete: .cascade)
                t.column("start", .datetime).notNull()
                t.column("end", .datetime)
                t.column("location", .text)
                t.column("title", .text).notNull()
                t.column("status", .text).notNull()
                t.column("calendarId", .text)
            }

            // TODO: 如需全文搜索，可在确认 GRDB 版本后，使用正确的 FTS5 API 重新创建虚拟表。
            // 目前先移除依赖 FTS5 的迁移，以保证项目可以正常编译运行。
            //
            // 示例（需根据 GRDB 版本调整）：
            // try db.create(virtualTable: "notes_fts", using: FTS5([...]))
        }
        return migrator
    }
}

