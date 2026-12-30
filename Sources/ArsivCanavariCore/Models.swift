import Darwin
import Foundation

public struct ScannedPhoto: Identifiable, Hashable, Sendable {
    public let id: URL
    public let url: URL
    public let size: Int64
    public let digest: String
    public let visualHash: UInt64
    public let averageLuminance: UInt8
    public let pixelWidth: Int?
    public let pixelHeight: Int?
    public let modified: Date?
    public let fileIdentifier: String?
    public let volumeIdentifier: String?

    public var name: String { url.lastPathComponent }
    public var formatName: String { url.pathExtension.uppercased() }
    public var formattedSize: String { ByteCountFormatter.string(fromByteCount: size, countStyle: .file) }
    public var dimensions: String? {
        guard let pixelWidth, let pixelHeight else { return nil }
        return "\(pixelWidth) × \(pixelHeight)"
    }
}

/// Rejects stale selections and symbolic links before a file is moved or sent to Trash.
public enum FileOperationSafety {
    public static func fileIdentifier(for url: URL) -> String? {
        guard url.isFileURL else { return nil }
        var info = stat()
        guard lstat(url.path, &info) == 0, info.st_mode & S_IFMT == S_IFREG else { return nil }
        return "\(info.st_dev):\(info.st_ino):\(info.st_birthtimespec.tv_sec):\(info.st_birthtimespec.tv_nsec)"
    }

    public static func isCurrent(_ photo: ScannedPhoto) -> Bool {
        let keys: Set<URLResourceKey> = [
            .isRegularFileKey, .isSymbolicLinkKey, .fileSizeKey, .contentModificationDateKey,
            .volumeIdentifierKey
        ]
        guard let values = try? photo.url.resourceValues(forKeys: keys),
              values.isSymbolicLink != true,
              values.isRegularFile == true,
              let fileSize = values.fileSize,
              Int64(fileSize) == photo.size,
              values.contentModificationDate == photo.modified else { return false }

        guard let expectedFileIdentifier = photo.fileIdentifier,
              fileIdentifier(for: photo.url) == expectedFileIdentifier else { return false }
        if let expectedVolumeIdentifier = photo.volumeIdentifier {
            guard values.volumeIdentifier.map({ String(describing: $0) }) == expectedVolumeIdentifier else { return false }
        }
        return true
    }
}

public struct DuplicateGroup: Identifiable, Hashable, Sendable {
    public enum Kind: Hashable, Sendable {
        case exact
        case visuallySimilar
    }

    public let digest: String
    public let photos: [ScannedPhoto]
    public let kind: Kind
    public var id: String { digest }
    public var wastedBytes: Int64 { photos.dropFirst().reduce(0) { $0 + $1.size } }
    public var totalBytes: Int64 { photos.reduce(0) { $0 + $1.size } }

    public func removingPhotos(at urls: Set<URL>) -> DuplicateGroup? {
        let remaining = photos.filter { !urls.contains($0.url) }
        guard remaining.count > 1 else { return nil }
        return DuplicateGroup(digest: digest, photos: remaining, kind: kind)
    }
}

/// Lightweight, private scan metadata. Image contents and thumbnails are never stored.
public struct ScanHistoryRecord: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public let completedAt: Date
    public let rootPaths: [String]
    public let exactGroupCount: Int
    public let visuallySimilarGroupCount: Int

    public init(
        id: UUID = UUID(),
        completedAt: Date = .now,
        rootPaths: [String],
        exactGroupCount: Int,
        visuallySimilarGroupCount: Int
    ) {
        self.id = id
        self.completedAt = completedAt
        self.rootPaths = rootPaths
        self.exactGroupCount = exactGroupCount
        self.visuallySimilarGroupCount = visuallySimilarGroupCount
    }
}

public enum ScanHistoryStore {
    public static let maximumRecords = 30

    public static func load(from url: URL) -> [ScanHistoryRecord] {
        guard let data = try? Data(contentsOf: url),
              let records = try? JSONDecoder().decode([ScanHistoryRecord].self, from: data) else { return [] }
        return Array(records.sorted { $0.completedAt > $1.completedAt }.prefix(maximumRecords))
    }

    public static func save(_ records: [ScanHistoryRecord], to url: URL) throws {
        let limited = Array(records.sorted { $0.completedAt > $1.completedAt }.prefix(maximumRecords))
        let data = try JSONEncoder().encode(limited)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: url, options: .atomic)
    }
}

public enum PhotoFileFormat {
    private static let protectedSourceExtensions: Set<String> = [
        "3fr", "arw", "cr2", "cr3", "dng", "fff", "iiq", "kdc", "mef", "mos", "mrw", "nef", "nrw", "psd",
        "orf", "pef", "raf", "raw", "rw2", "rwl", "srw", "x3f"
    ]

    public static func isProtectedSource(_ url: URL) -> Bool {
        protectedSourceExtensions.contains(url.pathExtension.lowercased())
    }
}

public enum DuplicateSelection {
    /// Selects as many files as possible while protecting at least one file in every group.
    public static func allDuplicates(in groups: [DuplicateGroup], protectRAW: Bool = true) -> Set<URL> {
        var selected = Set<URL>()
        var protected = protectRAW
            ? Set(groups.flatMap(\.photos).map(\.url).filter(PhotoFileFormat.isProtectedSource))
            : Set<URL>()

        for group in groups where !group.photos.isEmpty {
            let keeper = group.photos.first(where: { protected.contains($0.url) })
                ?? group.photos.first(where: { !selected.contains($0.url) && !PhotoFileFormat.isProtectedSource($0.url) })
                ?? group.photos.first(where: { !selected.contains($0.url) })
                ?? group.photos[0]
            protected.insert(keeper.url)

            for photo in group.photos where photo.url != keeper.url && !protected.contains(photo.url) {
                selected.insert(photo.url)
            }
        }
        return selected
    }

    public static func byExtension(_ extensionName: String, in groups: [DuplicateGroup]) -> Set<URL> {
        let normalizedExtension = extensionName.lowercased().trimmingCharacters(in: CharacterSet(charactersIn: "."))
        let matchingURLs = Set(groups.flatMap(\.photos).map(\.url).filter {
            $0.pathExtension.lowercased() == normalizedExtension
        })
        var selected = Set<URL>()
        var protected = Set(groups.flatMap(\.photos).map(\.url).filter { !matchingURLs.contains($0) })

        for group in groups where !group.photos.isEmpty {
            if group.photos.contains(where: { protected.contains($0.url) }) {
                for photo in group.photos where matchingURLs.contains(photo.url) && !protected.contains(photo.url) {
                    selected.insert(photo.url)
                }
                continue
            }
            let keeper = group.photos.first(where: { !selected.contains($0.url) }) ?? group.photos[0]
            selected.remove(keeper.url)
            protected.insert(keeper.url)
            for photo in group.photos where matchingURLs.contains(photo.url) && !protected.contains(photo.url) {
                selected.insert(photo.url)
            }
        }
        return selected
    }
}

public enum ScanState: Equatable {
    case idle
    case scanning
    case complete
    case cancelled
    case failed(String)
}
