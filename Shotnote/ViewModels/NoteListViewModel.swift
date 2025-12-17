import Foundation

@MainActor
final class NoteListViewModel: ObservableObject {
    @Published private(set) var notes: [Note] = []
    @Published var searchText: String = ""

    private let repository: NoteRepository

    init(repository: NoteRepository) {
        self.repository = repository
        loadNotes()
    }

    var filteredNotes: [Note] {
        let sorted = notes.sorted(by: sortByRecency)
        let trimmed = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.isEmpty == false else { return sorted }
        let results = repository.searchNotes(keyword: trimmed)
        return results.sorted(by: sortByRecency)
    }

    @discardableResult
    func addSampleNote() -> Note {
        let sample = Note(
            title: "示例：清理 Linux cache",
            content: """
echo 3 | sudo tee /proc/sys/vm/drop_caches
sync
""",
            command: "sync && echo 3 | sudo tee /proc/sys/vm/drop_caches",
            tags: [Tag(name: "linux"), Tag(name: "cache")],
            category: "命令"
        )
        repository.create(note: sample)
        loadNotes()
        return notes.first(where: { $0.id == sample.id }) ?? sample
    }

    @discardableResult
    func add(note: Note) -> Note {
        repository.create(note: note)
        loadNotes()
        return notes.first(where: { $0.id == note.id }) ?? note
    }

    func update(note: Note) {
        repository.update(note: note)
        loadNotes()
    }

    func delete(note: Note) {
        repository.delete(note: note)
        loadNotes()
    }

    func detailViewModel(for note: Note) -> NoteDetailViewModel? {
        // 使用 id 而不是整条 Note 比较，避免时间戳等字段在持久化往返后略有差异导致 contains 失败。
        guard let existing = notes.first(where: { $0.id == note.id }) else { return nil }
        return NoteDetailViewModel(note: existing, onSave: { [weak self] updated in
            self?.update(note: updated)
        })
    }

    private func loadNotes() {
        notes = repository.fetchNotes()
    }

    private func sortByRecency(_ lhs: Note, _ rhs: Note) -> Bool {
        if lhs.updatedAt != rhs.updatedAt {
            return lhs.updatedAt > rhs.updatedAt
        }
        return lhs.createdAt > rhs.createdAt
    }
}

