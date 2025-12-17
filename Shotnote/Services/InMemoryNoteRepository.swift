import Foundation

protocol NoteRepository {
    func fetchNotes() -> [Note]
    func searchNotes(keyword: String) -> [Note]
    func create(note: Note)
    func update(note: Note)
    func delete(note: Note)
}

/// 临时内存实现，便于在集成 SQLite/GRDB 前演示 MVVM 与 UI。
final class InMemoryNoteRepository: NoteRepository {
    private var storage: [Note] = [
        Note(
            title: "欢迎使用 Shotnote",
            content: "截屏即笔记，后续会在这里展示 OCR 与解析结果。",
            tags: [Tag(name: "welcome"), Tag(name: "demo")],
            category: "引导"
        )
    ]

    func fetchNotes() -> [Note] {
        storage
    }

    func searchNotes(keyword: String) -> [Note] {
        let trimmed = keyword.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard trimmed.isEmpty == false else { return fetchNotes() }
        return storage.filter { note in
            note.title?.lowercased().contains(trimmed) == true
            || note.content.lowercased().contains(trimmed)
            || note.command?.lowercased().contains(trimmed) == true
            || note.tags.contains(where: { $0.name.lowercased().contains(trimmed) })
        }
    }

    func create(note: Note) {
        storage.append(note)
    }

    func update(note: Note) {
        guard let index = storage.firstIndex(where: { $0.id == note.id }) else { return }
        storage[index] = note
    }

    func delete(note: Note) {
        storage.removeAll { $0.id == note.id }
    }
}

