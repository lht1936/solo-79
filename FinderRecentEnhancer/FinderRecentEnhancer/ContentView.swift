import SwiftUI
import Combine

struct ContentView: View {
    @StateObject private var viewModel = TimelineViewModel()
    @State private var selectedCategory: FileEventType?
    @State private var selectedFile: RecentFile?
    @State private var searchText = ""
    @State private var showAccessAlert = false

    var body: some View {
        NavigationSplitView {
            SidebarView(
                selectedCategory: $selectedCategory,
                viewModel: viewModel
            )
        } detail: {
            TimelineView(
                viewModel: viewModel,
                selectedCategory: selectedCategory,
                selectedFile: $selectedFile,
                searchText: searchText
            )
        }
        .searchable(text: $searchText, prompt: "搜索文件名或路径...")
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button {
                    viewModel.loadAllFiles()
                } label: {
                    Label("刷新", systemImage: "arrow.clockwise")
                }
                .help("刷新文件列表")

                Button {
                    showAccessAlert = true
                } label: {
                    Label("权限", systemImage: "lock.shield")
                }
                .help("检查磁盘访问权限")
            }
        }
        .alert("磁盘完全访问权限", isPresented: $showAccessAlert) {
            Button("打开系统设置") {
                FullDiskAccessChecker.shared.openSettings()
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("为了获取完整的最近文件记录，请在系统设置中授予此应用「完全磁盘访问权限」。\n\n系统设置 → 隐私与安全性 → 完全磁盘访问权限")
        }
        .onAppear {
            viewModel.loadAllFiles()
            viewModel.startMonitoring()
        }
        .onDisappear {
            viewModel.stopMonitoring()
        }
        .onReceive(NotificationCenter.default.publisher(for: .refreshData)) { _ in
            viewModel.loadAllFiles()
        }
    }
}
