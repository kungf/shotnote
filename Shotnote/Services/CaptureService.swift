import Foundation

/// 内建截屏服务：调用系统 `screencapture -is` 完成矩形选区截屏。
/// 截图保存到 `~/Library/Application Support/Shotnote/Captures/`，返回文件 URL。
final class CaptureService {
    private let captureDir: URL
    private let captureBinary: URL

    init() {
        self.captureDir = CaptureService.captureDirectory()
        self.captureBinary = CaptureService.locateScreencapture()
        try? FileManager.default.createDirectory(at: captureDir, withIntermediateDirectories: true)
    }

    /// 发起截屏。完成后通过回调返回文件 URL，失败返回错误。
    func captureScreen(completion: @escaping (Result<URL, Error>) -> Void) {
        let filename = CaptureService.timestampedFilename()
        let fileURL = captureDir.appendingPathComponent(filename)

        DispatchQueue.global(qos: .userInitiated).async {
            do {
                try self.runScreencapture(to: fileURL)
                DispatchQueue.main.async {
                    completion(.success(fileURL))
                }
            } catch {
                DispatchQueue.main.async {
                    completion(.failure(error))
                }
            }
        }
    }
}

// MARK: - Private
private extension CaptureService {
    static func captureDirectory() -> URL {
        let base = try? FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        return (base ?? URL(fileURLWithPath: NSTemporaryDirectory()))
            .appendingPathComponent("Shotnote")
            .appendingPathComponent("Captures", isDirectory: true)
    }

    static func timestampedFilename() -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let ts = formatter.string(from: Date())
        return "capture-\(ts).png"
    }

    static func locateScreencapture() -> URL {
        let candidates = [
            "/usr/sbin/screencapture",
            "/usr/bin/screencapture"
        ]
        for path in candidates where FileManager.default.isExecutableFile(atPath: path) {
            return URL(fileURLWithPath: path)
        }
        // 如果未找到，返回第一个路径用于错误提示
        return URL(fileURLWithPath: candidates[0])
    }

    func runScreencapture(to url: URL) throws {
        let process = Process()
        process.executableURL = captureBinary
        process.arguments = ["-is", url.path] // -i 交互选区，-s 静默不发声

        let stderrPipe = Pipe()
        process.standardError = stderrPipe

        try process.run()
        process.waitUntilExit()

        guard process.terminationStatus == 0 else {
            let errData = stderrPipe.fileHandleForReading.readDataToEndOfFile()
            let message = String(data: errData, encoding: .utf8) ?? "unknown error"
            throw NSError(domain: "CaptureService", code: Int(process.terminationStatus), userInfo: [NSLocalizedDescriptionKey: message])
        }
    }
}

