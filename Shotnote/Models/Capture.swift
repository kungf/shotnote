import Foundation

struct Capture: Identifiable, Hashable, Codable {
    let id: UUID
    var imagePath: String
    var ocrText: String
    var createdAt: Date
    var source: CaptureSource

    init(
        id: UUID = UUID(),
        imagePath: String,
        ocrText: String,
        createdAt: Date = .now,
        source: CaptureSource
    ) {
        self.id = id
        self.imagePath = imagePath
        self.ocrText = ocrText
        self.createdAt = createdAt
        self.source = source
    }
}

enum CaptureSource: String, Codable {
    case screenshot
    case paste
}

