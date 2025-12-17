import SwiftUI

struct NoteListView: View {
    @EnvironmentObject private var viewModel: NoteListViewModel
    @Binding var selectedNote: Note?

    var body: some View {
        VStack {
            searchBar
            List {
                ForEach(viewModel.filteredNotes) { note in
                    NoteRow(
                        note: note,
                        isSelected: note.id == selectedNote?.id
                    )
                    .contentShape(Rectangle())
                    .onTapGesture {
                        selectedNote = note
                    }
                    .contextMenu {
                        Button("删除") {
                            viewModel.delete(note: note)
                            if selectedNote?.id == note.id {
                                selectedNote = nil
                            }
                        }
                    }
                }
            }
        }
        .toolbar {
            ToolbarItemGroup {
                Button {
                    let created = viewModel.addSampleNote()
                    selectedNote = created
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
    }

    private var searchBar: some View {
        TextField("搜索标题、内容、标签、命令…", text: $viewModel.searchText)
            .textFieldStyle(.roundedBorder)
            .padding([.top, .horizontal])
    }
}

private struct NoteRow: View {
    let note: Note
    let isSelected: Bool

    var body: some View {
        Text(note.title ?? "未命名笔记")
            .font(.body)
            .padding(.vertical, 4)
        .padding(.vertical, 4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            isSelected
            ? Color.accentColor.opacity(0.15)
            : Color.clear
        )
    }
}

#Preview {
    NoteListView(selectedNote: .constant(nil))
        .environmentObject(NoteListViewModel(repository: InMemoryNoteRepository()))
}

