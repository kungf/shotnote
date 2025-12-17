import Foundation

@MainActor
final class NoteDetailViewModel: ObservableObject, Identifiable {
    @Published var note: Note
    let onSave: (Note) -> Void

    init(note: Note, onSave: @escaping (Note) -> Void) {
        self.note = note
        self.onSave = onSave
    }

    func save() {
        note.updatedAt = Date()
        note.lastAccessedAt = Date()
        onSave(note)
    }
}

