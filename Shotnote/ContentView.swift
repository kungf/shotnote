import SwiftUI
import AppKit

struct ContentView: View {
    @EnvironmentObject private var noteListViewModel: NoteListViewModel
    @State private var selectedNote: Note?
    @Binding var pendingCaptureURL: URL?
    @State private var isRecognizing: Bool = false
    @State private var ocrErrorMessage: String?

    var body: some View {
        NavigationSplitView {
            NoteListView(selectedNote: $selectedNote)
                .environmentObject(noteListViewModel)
        } detail: {
            if let note = selectedNote,
               let detailViewModel = noteListViewModel.detailViewModel(for: note) {
                // 当选中的笔记发生变化时，强制 SwiftUI 重新创建详情视图，避免状态混乱
                NoteDetailView(viewModel: detailViewModel)
                    .id(note.id)
            } else {
                ContentPlaceholder()
            }
        }
        .sheet(isPresented: Binding(
            get: { pendingCaptureURL != nil },
            set: { isPresented in
                if isPresented == false {
                    pendingCaptureURL = nil
                }
            }
        )) {
            if let url = pendingCaptureURL {
                CapturePreviewSheet(
                    imageURL: url,
                    isRecognizing: isRecognizing,
                    errorMessage: ocrErrorMessage,
                    onGenerateTextNote: {
                        generateTextNote(from: url)
                    },
                    onCancel: {
                        pendingCaptureURL = nil
                    }
                )
            }
        }
    }

    private func generateTextNote(from url: URL) {
        isRecognizing = true
        ocrErrorMessage = nil

        Task {
            let recognizedText: String
            do {
                recognizedText = try await OCRService.shared.recognizeText(from: url)
            } catch {
                recognizedText = ""
                await MainActor.run {
                    ocrErrorMessage = "OCR 失败：\(error.localizedDescription)"
                    isRecognizing = false
                }
                return
            }

            await MainActor.run {
                let content = recognizedText.isEmpty
                    ? "（未识别出文本）\n\n截图文件：\(url.path)"
                    : recognizedText

                // 使用 AI 服务生成标题和提取标签
                let aiTitle = AIService.shared.generateTitle(from: content)
                let title = aiTitle ?? makeTitle(from: content)
                
                let aiTags = AIService.shared.extractTags(from: content, maxCount: 5)
                var tags = aiTags.map { Tag(name: $0) }
                // 保留原有的 screenshot 标签
                if !tags.contains(where: { $0.name == "screenshot" }) {
                    tags.insert(Tag(name: "screenshot"), at: 0)
                }

                let note = Note(
                    title: title,
                    content: content,
                    tags: tags,
                    category: "截屏"
                )
                let created = noteListViewModel.add(note: note)
                selectedNote = created
                pendingCaptureURL = nil
                isRecognizing = false
            }
        }
    }

    private func makeTitle(from text: String) -> String {
        let lines = text
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }

        guard let first = lines.first else {
            return "截屏笔记"
        }

        return first.count > 40 ? String(first.prefix(40)) + "…" : first
    }
}

private struct ContentPlaceholder: View {
    var body: some View {
        VStack(spacing: 12) {
            Text("选择或创建一条笔记")
                .font(.title3)
                .foregroundColor(.secondary)
            Text("使用左侧列表选择，或按 ⌘N 新建。")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview {
    ContentView(pendingCaptureURL: .constant(nil))
        .environmentObject(NoteListViewModel(repository: InMemoryNoteRepository()))
}

// MARK: - 截屏预览弹窗

private struct CapturePreviewSheet: View {
    let imageURL: URL
    let isRecognizing: Bool
    let errorMessage: String?
    let onGenerateTextNote: () -> Void
    let onCancel: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            Text("截屏预览")
                .font(.title3)

            if let nsImage = NSImage(contentsOf: imageURL) {
                Image(nsImage: nsImage)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: 600, maxHeight: 400)
                    .cornerRadius(8)
                    .shadow(radius: 4)
            } else {
                Text("无法加载截图：\(imageURL.lastPathComponent)")
                    .foregroundColor(.secondary)
            }

            HStack {
                Button("取消") {
                    onCancel()
                }
                .keyboardShortcut(.escape, modifiers: [])

                Spacer()

                Button("生成文本笔记") {
                    onGenerateTextNote()
                }
                .disabled(isRecognizing)
                .keyboardShortcut(.defaultAction)
            }

            if isRecognizing {
                HStack(spacing: 8) {
                    ProgressView()
                    Text("正在识别文本…")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
            }

            if let errorMessage {
                Text(errorMessage)
                    .font(.footnote)
                    .foregroundColor(.red)
            }
        }
        .padding()
        .frame(minWidth: 520, minHeight: 420)
    }
}


