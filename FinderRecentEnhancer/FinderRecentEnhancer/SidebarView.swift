import SwiftUI

struct SidebarView: View {
    @Binding var selectedCategory: FileEventType?
    @ObservedObject var viewModel: TimelineViewModel

    var body: some View {
        List(selection: $selectedCategory) {
            Section("分类") {
                sidebarItem(category: nil, title: "所有文件", icon: "folder.fill", count: viewModel.files.count, color: .primary)

                ForEach(FileEventType.allCases) { category in
                    sidebarItem(
                        category: category,
                        title: category.rawValue,
                        icon: category.systemImage,
                        count: viewModel.countForCategory(category),
                        color: category.color
                    )
                }
            }

            Section("统计") {
                statsRow(label: "今天", count: viewModel.todayCount)
                statsRow(label: "本周", count: viewModel.weekCount)
                statsRow(label: "本月", count: viewModel.monthCount)
            }

            Section("信息") {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Circle().fill(Color.blue.gradient).frame(width: 8, height: 8)
                        Text("打开")
                            .font(.caption)
                    }
                    HStack {
                        Circle().fill(Color.orange.gradient).frame(width: 8, height: 8)
                        Text("修改")
                            .font(.caption)
                    }
                    HStack {
                        Circle().fill(Color.green.gradient).frame(width: 8, height: 8)
                        Text("下载")
                            .font(.caption)
                    }
                }
                .padding(.vertical, 4)
            }
        }
        .listStyle(.sidebar)
        .navigationTitle("Finder 最近文件增强器")
    }

    private func sidebarItem(category: FileEventType?, title: String, icon: String, count: Int, color: Color) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(color)
                .frame(width: 20)

            Text(title)

            Spacer()

            Text("\(count)")
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(.quaternary, in: Capsule())
        }
        .tag(category)
    }

    private func statsRow(label: String, count: Int) -> some View {
        HStack {
            Text(label)
                .font(.subheadline)
            Spacer()
            Text("\(count)")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}
