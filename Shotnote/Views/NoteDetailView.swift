import SwiftUI
#if canImport(MarkdownUI)
import MarkdownUI
#endif

struct NoteDetailView: View {
    @ObservedObject var viewModel: NoteDetailViewModel
    @State private var editedNote: Note
    @State private var newTagText: String = ""
    @State private var isAddingTag: Bool = false
    // 默认进入编辑模式，避免一上来就进行较重的 Markdown 渲染导致感觉卡顿
    @State private var isPreviewMode: Bool = false

    init(viewModel: NoteDetailViewModel) {
        self.viewModel = viewModel
        _editedNote = State(initialValue: viewModel.note)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                TextField("标题", text: Binding(
                    get: { editedNote.title ?? "" },
                    set: { editedNote.title = $0 }
                ))
                .font(.title3)
                .textFieldStyle(.roundedBorder)

                Spacer()

                Picker("", selection: $isPreviewMode) {
                    Text("编辑").tag(false)
                    Text("预览").tag(true)
                }
                .pickerStyle(.segmented)
                .frame(width: 140)
            }

            // 标签行：展示当前所有 Tag，并提供添加/删除能力
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(editedNote.tags) { tag in
                        HStack(spacing: 4) {
                            Text(tag.name)
                                .font(.caption)
                            Button {
                                editedNote.tags.removeAll { $0.id == tag.id }
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.caption2)
                            }
                            .buttonStyle(.borderless)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.gray.opacity(0.15))
                        .cornerRadius(12)
                    }

                    Button {
                        isAddingTag = true
                    } label: {
                        Image(systemName: "plus")
                            .font(.caption)
                            .padding(6)
                            .background(Color.gray.opacity(0.15))
                            .cornerRadius(12)
                    }
                    .buttonStyle(.borderless)
                }
                .padding(.vertical, 4)
            }

            if isPreviewMode {
                #if canImport(MarkdownUI)
                // 使用 MarkdownUI 渲染更丰富的 Markdown 预览
                ScrollView {
                    Markdown(editedNote.content)
                        .markdownTheme(.gitHub)
                        .frame(maxWidth: .infinity, alignment: .topLeading)
                        .padding(8)
                }
                .background(Color(NSColor.textBackgroundColor))
                .cornerRadius(6)
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(Color.gray.opacity(0.2))
                )
                .frame(minHeight: 220)
                #else
                // 回退到系统自带的 Markdown 渲染
                ScrollView {
                    // 为了在预览中保留每一行的换行效果，将单个换行转换为 Markdown 的硬换行。
                    let normalized = editedNote.content
                        .replacingOccurrences(of: "\r\n", with: "\n")
                        .replacingOccurrences(of: "\n", with: "  \n")

                    if let attributed = try? AttributedString(markdown: normalized) {
                        Text(attributed)
                            .frame(maxWidth: .infinity, alignment: .topLeading)
                            .padding(8)
                    } else {
                        Text(editedNote.content)
                            .font(.body.monospaced())
                            .frame(maxWidth: .infinity, alignment: .topLeading)
                            .padding(8)
                    }
                }
                .background(Color(NSColor.textBackgroundColor))
                .cornerRadius(6)
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(Color.gray.opacity(0.2))
                )
                .frame(minHeight: 220)
                #endif
            } else {
                TextEditor(text: $editedNote.content)
                    .font(.body)
                    .border(Color.gray.opacity(0.2))
                    .frame(minHeight: 220)
            }

            HStack {
                Spacer()
                Button("保存") {
                    viewModel.note = editedNote
                    viewModel.save()
                }
                .keyboardShortcut("s", modifiers: [.command])
            }
        }
        .padding()
        .sheet(isPresented: $isAddingTag) {
            VStack(spacing: 12) {
                Text("添加标签")
                    .font(.headline)

                TextField("标签名", text: $newTagText)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 260)

                HStack {
                    Button("取消") {
                        isAddingTag = false
                        newTagText = ""
                    }
                    .keyboardShortcut(.cancelAction)

                    Spacer()

                    Button("添加") {
                        let trimmed = newTagText.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard trimmed.isEmpty == false else { return }
                        let tag = Tag(name: trimmed)
                        if editedNote.tags.contains(where: { $0.name == trimmed }) == false {
                            editedNote.tags.append(tag)
                        }
                        newTagText = ""
                        isAddingTag = false
                    }
                    .keyboardShortcut(.defaultAction)
                }
                .frame(width: 260)
            }
            .padding()
            .frame(minWidth: 320)
        }
        .onAppear {
            // 初次出现时同步当前选中的笔记内容
            editedNote = viewModel.note
        }
        .onChange(of: viewModel.note.id) { _ in
            // 当选中的笔记发生变化时，更新右侧编辑/预览内容
            editedNote = viewModel.note
        }
    }
}

#Preview {
    let vm = NoteDetailViewModel(
        note: Note(title: "示例", content: "内容"),
        onSave: { _ in }
    )
    return NoteDetailView(viewModel: vm)
}

