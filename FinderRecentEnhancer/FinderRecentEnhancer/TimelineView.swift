import SwiftUI
import AppKit

struct TimelineView: View {
    @ObservedObject var viewModel: TimelineViewModel
    let selectedCategory: FileEventType?
    @Binding var selectedFile: RecentFile?
    let searchText: String

    var filteredFiles: [RecentFile] {
        var files = viewModel.filesForCategory(selectedCategory)
        if !searchText.isEmpty {
            files = files.filter { file in
                file.name.localizedCaseInsensitiveContains(searchText) ||
                file.path.localizedCaseInsensitiveContains(searchText)
            }
        }
        return files
    }

    var groupedFiles: [(DateGroup, [RecentFile])] {
        viewModel.groupedByDate(filteredFiles)
    }

    var body: some View {
        Group {
            if viewModel.isLoading && viewModel.files.isEmpty {
                loadingView
            } else if filteredFiles.isEmpty {
                emptyView
            } else {
                timelineList
            }
        }
        .navigationTitle(selectedCategory?.rawValue ?? "所有文件")
    }

    private var loadingView: some View {
        VStack(spacing: 16) {
            ProgressView()
                .scaleEffect(1.5)
            Text("正在扫描文件...")
                .font(.headline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var emptyView: some View {
        VStack(spacing: 16) {
            Image(systemName: "doc.text.magnifyingglass")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)
            Text("没有找到文件")
                .font(.headline)
                .foregroundStyle(.secondary)
            Text(searchText.isEmpty ? "请尝试刷新或切换分类" : "请尝试其他搜索关键词")
                .font(.subheadline)
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var timelineList: some View {
        List(selection: $selectedFile) {
            ForEach(groupedFiles, id: \.0.id) { group, files in
                Section {
                    ForEach(files) { file in
                        FileRowView(file: file)
                        .tag(file)
                        .contextMenu {
                            Button("在 Finder 中显示") {
                                revealInFinder(file: file)
                            }
                            Button("打开文件") {
                                openFile(file: file)
                            }
                            Divider()
                            Button("拷贝路径") {
                                copyPath(file: file)
                            }
                        }
                    }
                } header: {
                    sectionHeader(group: group, count: files.count)
                }
            }
        }
        .listStyle(.inset)
    }

    private func sectionHeader(group: DateGroup, count: Int) -> some View {
        HStack(spacing: 6) {
            Image(systemName: group.systemImage)
                .foregroundStyle(.secondary)
            Text(group.rawValue)
                .font(.headline)
            Text("(\(count))")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private func revealInFinder(file: RecentFile) {
        NSWorkspace.shared.selectFile(file.path, inFileViewerRootedAtPath: "")
    }

    private func openFile(file: RecentFile) {
        NSWorkspace.shared.open(file.url)
    }

    private func copyPath(file: RecentFile) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(file.path, forType: .string)
    }
}

struct FileRowView: View {
    let file: RecentFile
    @State private var icon: NSImage?

    var body: some View {
        HStack(spacing: 12) {
            typeIndicator

            if let icon = icon {
                Image(nsImage: icon)
                    .resizable()
                    .frame(width: 32, height: 32)
            } else {
                Image(systemName: "doc")
                    .font(.title2)
                    .frame(width: 32, height: 32)
                    .foregroundStyle(.secondary)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(file.name)
                    .font(.body)
                    .lineLimit(1)

                HStack(spacing: 8) {
                    Text(file.path)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)

                    Spacer()

                    Text(file.formattedSize)
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Text(file.formattedTime)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 4)
        .onAppear {
            loadIcon()
        }
    }

    private var typeIndicator: some View {
        Circle()
            .fill(file.eventType.color.gradient)
            .frame(width: 8, height: 8)
            .help(file.eventType.rawValue)
    }

    private func loadIcon() {
        DispatchQueue.global(qos: .userInitiated).async {
            let nsIcon = NSWorkspace.shared.icon(forFile: file.path)
            nsIcon.size = NSSize(width: 32, height: 32)
            DispatchQueue.main.async {
                icon = nsIcon
            }
        }
    }
}
