import Foundation
import SwiftUI

@MainActor
class TimelineViewModel: ObservableObject {
    @Published var files: [RecentFile] = []
    @Published var isLoading = false

    private let monitorService = FileMonitorService()
    private var refreshTimer: Timer?
    private var debounceTask: Task<Void, Never>?

    var openedFiles: [RecentFile] {
        files.filter { $0.eventType == .opened }
    }

    var modifiedFiles: [RecentFile] {
        files.filter { $0.eventType == .modified }
    }

    var downloadedFiles: [RecentFile] {
        files.filter { $0.eventType == .downloaded }
    }

    var todayCount: Int {
        let calendar = Calendar.current
        return files.filter { calendar.isDateInToday($0.date) }.count
    }

    var weekCount: Int {
        guard let weekAgo = Calendar.current.date(byAdding: .day, value: -7, to: Date()) else { return 0 }
        return files.filter { $0.date > weekAgo }.count
    }

    var monthCount: Int {
        guard let monthAgo = Calendar.current.date(byAdding: .day, value: -30, to: Date()) else { return 0 }
        return files.filter { $0.date > monthAgo }.count
    }

    func countForCategory(_ category: FileEventType) -> Int {
        files.filter { $0.eventType == category }.count
    }

    func loadAllFiles() {
        debounceTask?.cancel()
        debounceTask = Task {
            isLoading = true

            let opened = await Task.detached {
                SpotlightService.shared.fetchRecentOpened()
            }.value

            let modified = await Task.detached {
                SpotlightService.shared.fetchRecentModified()
            }.value

            let downloaded = await Task.detached {
                SpotlightService.shared.fetchRecentDownloaded()
            }.value

            var allFiles = opened + modified + downloaded
            allFiles.sort { $0.date > $1.date }

            if !Task.isCancelled {
                self.files = allFiles
                self.isLoading = false
            }
        }
    }

    func startMonitoring() {
        monitorService.onFilesChanged = { [weak self] in
            Task { @MainActor in
                self?.loadAllFiles()
            }
        }

        let homePath = FileManager.default.homeDirectoryForCurrentUser.path
        let downloadsPath = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first?.path ?? ""
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first?.path ?? ""

        monitorService.startMonitoring(paths: [homePath, downloadsPath, documentsPath])

        refreshTimer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.loadAllFiles()
            }
        }
    }

    func stopMonitoring() {
        monitorService.stopMonitoring()
        refreshTimer?.invalidate()
        refreshTimer = nil
        debounceTask?.cancel()
    }

    func filesForCategory(_ category: FileEventType?) -> [RecentFile] {
        guard let category = category else { return files }
        return files.filter { $0.eventType == category }
    }

    func groupedByDate(_ files: [RecentFile]) -> [(DateGroup, [RecentFile])] {
        let grouped = Dictionary(grouping: files) { DateGroup.group(for: $0.date) }
        return DateGroup.allCases.compactMap { group in
            guard let groupFiles = grouped[group] else { return nil }
            return (group, groupFiles.sorted { $0.date > $1.date })
        }
    }
}
