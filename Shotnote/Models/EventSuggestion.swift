import Foundation

struct EventSuggestion: Identifiable, Hashable, Codable {
    let id: UUID
    var noteId: UUID
    var start: Date
    var end: Date?
    var location: String?
    var title: String
    var status: EventStatus
    var calendarId: String?

    init(
        id: UUID = UUID(),
        noteId: UUID,
        start: Date,
        end: Date? = nil,
        location: String? = nil,
        title: String,
        status: EventStatus = .pending,
        calendarId: String? = nil
    ) {
        self.id = id
        self.noteId = noteId
        self.start = start
        self.end = end
        self.location = location
        self.title = title
        self.status = status
        self.calendarId = calendarId
    }
}

enum EventStatus: String, Codable {
    case pending
    case accepted
    case ignored
}

