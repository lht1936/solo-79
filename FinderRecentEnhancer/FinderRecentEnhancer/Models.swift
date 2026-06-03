import Foundation
import SwiftUI

enum FileEventType: String, CaseIterable, Identifiable {
    case opened = "最近打开"
    case modified = "最近修改"
    case downloaded = "最近下载"

    var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .opened: return "eye.fill"
        case .modified: return "pencil.circle.fill"
        case .downloaded: return "arrow.down.circle.fill"
        }
    }

    var color: Color {
        switch self {
        case .opened: return .blue
        case .modified: return .orange
        case .downloaded: return .green
        }
    }

    var spotlightQuery: String {
        switch self {
        case .opened: return "kMDItemLastUsedDate >= $time.today(-30)"
        case .modified: return "kMDItemContentModificationDate >= $time.today(-30)"
        case .downloaded: return ""
        }
    }
}

struct RecentFile: Identifiable, Hashable {
    let id = UUID()
    let url: URL
    let name: String
    let path: String
    let eventType: FileEventType
    let date: Date
    let fileSize: Int64?
    let fileType: String?

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    static func == (lhs: RecentFile, rhs: RecentFile) -> Bool {
        lhs.id == rhs.id
    }

    var formattedSize: String {
        guard let size = fileSize else { return "—" }
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        return formatter.string(fromByteCount: size)
    }

    var formattedTime: String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        formatter.dateStyle = .none
        return formatter.string(from: date)
    }

    var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

enum DateGroup: String, CaseIterable, Identifiable {
    case today = "今天"
    case yesterday = "昨天"
    case lastWeek = "最近 7 天"
    case lastMonth = "最近 30 天"
    case earlier = "更早"

    var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .today: return "sun.max.fill"
        case .yesterday: return "moon.fill"
        case .lastWeek: return "calendar"
        case .lastMonth: return "calendar.badge.clock"
        case .earlier: return "clock.arrow.circlepath"
        }
    }

    static func group(for date: Date) -> DateGroup {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) { return .today }
        if calendar.isDateInYesterday(date) { return .yesterday }
        if let weekAgo = calendar.date(byAdding: .day, value: -7, to: Date()), date > weekAgo { return .lastWeek }
        if let monthAgo = calendar.date(byAdding: .day, value: -30, to: Date()), date > monthAgo { return .lastMonth }
        return .earlier
    }
}

@MainActor
class FullDiskAccessChecker: Sendable {
    static let shared = FullDiskAccessChecker()

    var hasFullDiskAccess: Bool {
        let url = URL(fileURLWithPath: "/Library/Application Support/com.apple.TCC/TCC.db")
        return FileManager.default.isReadableFile(atPath: url.path)
    }

    func openSettings() {
        let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles")!
        NSWorkspace.shared.open(url)
    }
}
