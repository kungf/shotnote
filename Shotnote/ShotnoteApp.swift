import SwiftUI
import AppKit
import Carbon.HIToolbox

@main
struct ShotnoteApp: App {
    private let databaseService: DatabaseService?
    private let captureService = CaptureService()
    @StateObject private var noteListViewModel: NoteListViewModel
    @State private var pendingCaptureURL: URL?

    init() {
        if let dbService = try? DatabaseService() {
            self.databaseService = dbService
            let repository = GRDBNoteRepository(dbQueue: dbService.dbQueue)
            _noteListViewModel = StateObject(wrappedValue: NoteListViewModel(repository: repository))
        } else {
            self.databaseService = nil
            let repository = InMemoryNoteRepository()
            _noteListViewModel = StateObject(wrappedValue: NoteListViewModel(repository: repository))
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView(pendingCaptureURL: $pendingCaptureURL)
                .environmentObject(noteListViewModel)
                .onAppear {
                    // 注册系统级全局快捷键：Control + Command + 0
                    GlobalHotKeyCenter.shared.registerScreenshotHotKey {
                        captureAndCreateNote()
                    }
                }
        }
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("新建笔记") {
                    noteListViewModel.addSampleNote()
                }
                .keyboardShortcut("n", modifiers: [.command])

                Button("截屏并记录") {
                    captureAndCreateNote()
                }
                .keyboardShortcut("0", modifiers: [.command, .control])
            }
        }
    }

    /// 统一的截屏并创建笔记逻辑，可同时被菜单项和全局快捷键调用。
    private func captureAndCreateNote() {
        captureService.captureScreen { result in
            switch result {
            case .success(let url):
                print("[Capture] saved to \(url.path)")
                DispatchQueue.main.async {
                    NSApplication.shared.activate(ignoringOtherApps: true)
                    pendingCaptureURL = url
                }
            case .failure(let error):
                print("[Capture] failed: \(error.localizedDescription)")
            }
        }
    }
}

// MARK: - 全局快捷键中心（使用 Carbon RegisterEventHotKey）

final class GlobalHotKeyCenter {
    static let shared = GlobalHotKeyCenter()

    private var hotKeyRef: EventHotKeyRef?
    private var eventHandlerRef: EventHandlerRef?
    private var handler: (() -> Void)?

    private init() {}

    /// 注册 Control + Command + 0 作为全局截屏快捷键。
    func registerScreenshotHotKey(_ handler: @escaping () -> Void) {
        self.handler = handler

        // 如果已经注册过，先移除旧的
        if let hotKeyRef {
            UnregisterEventHotKey(hotKeyRef)
            self.hotKeyRef = nil
        }
        if let eventHandlerRef {
            RemoveEventHandler(eventHandlerRef)
            self.eventHandlerRef = nil
        }

        var eventSpec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard),
                                      eventKind: UInt32(kEventHotKeyPressed))

        // 安装事件处理器
        InstallEventHandler(GetApplicationEventTarget(), { _, event, _ in
            guard let event = event else { return noErr }

            var hotKeyID = EventHotKeyID()
            let status = GetEventParameter(
                event,
                EventParamName(kEventParamDirectObject),
                EventParamType(typeEventHotKeyID),
                nil,
                MemoryLayout.size(ofValue: hotKeyID),
                nil,
                &hotKeyID
            )

            if status == noErr, hotKeyID.id == 1 {
                GlobalHotKeyCenter.shared.invokeHandler()
            }

            return noErr
        }, 1, &eventSpec, nil, &eventHandlerRef)

        // 注册 Control + Command + 0
        let keyCode: UInt32 = UInt32(kVK_ANSI_0)
        let modifiers: UInt32 = UInt32(controlKey | cmdKey)

        var hotKeyID = EventHotKeyID(signature: OSType(0x53484F54), // 'SHOT'
                                     id: 1)

        RegisterEventHotKey(
            keyCode,
            modifiers,
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &hotKeyRef
        )
    }

    private func invokeHandler() {
        handler?()
    }
}


