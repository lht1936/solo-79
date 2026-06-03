import Foundation
import CoreServices

final class SpotlightService: Sendable {
    static let shared = SpotlightService()

    private init() {}

    func fetchRecentOpened(limit: Int = 200) -> [RecentFile] {
        let predicate = "kMDItemLastUsedDate >= $time.today(-30)"
        return Self.executeQuery(predicate: predicate, sortAttribute: kMDItemLastUsedDate as String, eventType: .opened, limit: limit)
    }

    func fetchRecentModified(limit: Int = 200) -> [RecentFile] {
        let predicate = "kMDItemContentModificationDate >= $time.today(-30)"
        return Self.executeQuery(predicate: predicate, sortAttribute: kMDItemContentModificationDate as String, eventType: .modified, limit: limit)
    }

    func fetchRecentDownloaded(limit: Int = 200) -> [RecentFile] {
        return Self.scanDownloadsDirectory(limit: limit)
    }

    private static func scanDownloadsDirectory(limit: Int) -> [RecentFile] {
        let fileManager = FileManager.default
        guard let downloadsURL = fileManager.urls(for: .downloadsDirectory, in: .userDomainMask).first else { return [] }

        guard let enumerator = fileManager.enumerator(
            at: downloadsURL,
            includingPropertiesForKeys: [.contentModificationDateKey, .fileSizeKey, .creationDateKey, .isDirectoryKey],
            options: [.skipsHiddenFiles, .skipsSubdirectoryDescendants]
        ) else { return [] }

        var files: [RecentFile] = []
        for case let fileURL as URL in enumerator {
            do {
                let resourceValues = try fileURL.resourceValues(forKeys: [.contentModificationDateKey, .fileSizeKey, .creationDateKey, .isDirectoryKey])
                if resourceValues.isDirectory == true { continue }
                guard let date = resourceValues.creationDate ?? resourceValues.contentModificationDate else { continue }

                let file = RecentFile(
                    url: fileURL,
                    name: fileURL.lastPathComponent,
                    path: fileURL.path,
                    eventType: .downloaded,
                    date: date,
                    fileSize: resourceValues.fileSize.map { Int64($0) },
                    fileType: fileURL.pathExtension
                )
                files.append(file)
            } catch {
                continue
            }
        }

        files.sort { $0.date > $1.date }
        return Array(files.prefix(limit))
    }

    private static func executeQuery(predicate: String, sortAttribute: String, eventType: FileEventType, limit: Int) -> [RecentFile] {
        guard let query = MDQueryCreate(nil, predicate as CFString, [sortAttribute] as CFArray, nil) else { return [] }

        MDQuerySetSortOrder(query, [sortAttribute] as CFArray)

        guard MDQueryExecute(query, 1) else { return [] }

        var files: [RecentFile] = []
        let count = MDQueryGetResultCount(query)

        for i in 0..<min(Int(count), limit) {
            guard let pointer = MDQueryGetResultAtIndex(query, i) else { continue }
            let item = pointer.assumingMemoryBound(to: CFTypeRef.self).pointee
            guard CFGetTypeID(item) == MDItemGetTypeID() else { continue }
            let mdItem = item as! MDItem

            let name = MDItemCopyAttribute(mdItem, kMDItemDisplayName) as? String ?? "Unknown"
            let path = MDItemCopyAttribute(mdItem, kMDItemPath) as? String ?? ""
            guard !path.isEmpty else { continue }

            let dateAttribute: CFString
            switch eventType {
            case .opened: dateAttribute = kMDItemLastUsedDate
            case .modified: dateAttribute = kMDItemContentModificationDate
            case .downloaded: dateAttribute = kMDItemDateAdded
            }
            let date = MDItemCopyAttribute(mdItem, dateAttribute) as? Date ?? Date.distantPast
            let fileSize = MDItemCopyAttribute(mdItem, kMDItemFSSize) as? Int64
            let contentType = MDItemCopyAttribute(mdItem, kMDItemContentType) as? String

            let url = URL(fileURLWithPath: path)
            let file = RecentFile(
                url: url,
                name: name,
                path: path,
                eventType: eventType,
                date: date,
                fileSize: fileSize,
                fileType: contentType
            )
            files.append(file)
        }

        return files
    }
}
