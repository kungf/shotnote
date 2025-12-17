import Foundation
import Vision

/// 简单封装 Apple Vision 的文本识别，用于将截图转换为可搜索的文本。
final class OCRService {
    static let shared = OCRService()

    private init() {}

    /// 对给定图片 URL 执行 OCR，返回识别出的纯文本（按行拼接）。
    func recognizeText(from imageURL: URL) async throws -> String {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true
        request.recognitionLanguages = ["zh-Hans", "en"] // 中英优先

        return try await withCheckedThrowingContinuation { continuation in
            do {
                let handler = try VNImageRequestHandler(url: imageURL, options: [:])
                try handler.perform([request])

                let observations = request.results as? [VNRecognizedTextObservation] ?? []
                let lines: [String] = observations.compactMap { obs in
                    obs.topCandidates(1).first?.string.trimmingCharacters(in: .whitespacesAndNewlines)
                }.filter { $0.isEmpty == false }

                continuation.resume(returning: lines.joined(separator: "\n"))
            } catch {
                continuation.resume(throwing: error)
            }
        }
    }
}


