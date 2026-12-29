import CoreGraphics
import CryptoKit
import Foundation
import ImageIO
import UniformTypeIdentifiers

public enum DuplicateScanner {
    private static let rawExtensions: Set<String> = [
        "3fr", "arw", "cr2", "cr3", "dng", "fff", "iiq", "kdc", "mef", "mos", "mrw", "nef", "nrw",
        "orf", "pef", "raf", "raw", "rw2", "rwl", "srw", "x3f"
    ]
    private static let commonImageExtensions: Set<String> = [
        "avif", "bmp", "gif", "heic", "heif", "jpeg", "jpg", "jxl", "png", "psd", "tif", "tiff", "webp"
    ]
    // dHash is deliberately used as a candidate finder: it works on a small rendered
    // preview, so RAW/JPEG/HEIC copies can be compared without decoding full resolution.
    public static func scan(
        _ roots: [URL],
        visualTolerance: Int,
        onProgress: @Sendable (Double, String) -> Void = { _, _ in }
    ) async throws -> [DuplicateGroup] {
        let candidateKeys: Set<URLResourceKey> = [.isRegularFileKey, .fileSizeKey, .contentModificationDateKey]
        let reviewFolderName = "Arşiv Canavarı İnceleme"
        var candidates: [URL: ScanCandidate] = [:]
        for (rootIndex, root) in roots.enumerated() {
            try Task.checkCancellation()
            onProgress(Double(rootIndex) / Double(max(roots.count, 1)) * 0.08, "Klasörler listeleniyor…")
            guard let enumerator = FileManager.default.enumerator(
                at: root,
                includingPropertiesForKeys: nil,
                options: [.skipsHiddenFiles, .skipsPackageDescendants],
                errorHandler: { _, _ in true }
            ) else { continue }
            var visited = 0
            while let url = enumerator.nextObject() as? URL {
                visited += 1
                if visited.isMultiple(of: 256) {
                    try Task.checkCancellation()
                    let rootProgress = Double(rootIndex) / Double(max(roots.count, 1)) * 0.07
                    onProgress(rootProgress + 0.01, "Dosyalar listeleniyor · \(visited) öğe · \(candidates.count) görsel")
                }
                if url.lastPathComponent == reviewFolderName {
                    if (try? url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true {
                        enumerator.skipDescendants()
                    }
                    continue
                }
                // Most archive entries are not images. Avoid asking the external volume
                // for size/date metadata until the extension says the file is relevant.
                guard isImageURL(url) else { continue }
                do {
                    let values = try url.resourceValues(forKeys: candidateKeys)
                    guard values.isRegularFile == true,
                          let size = values.fileSize,
                          size > 0 else { continue }
                    candidates[url] = ScanCandidate(url: url, size: Int64(size), modified: values.contentModificationDate)
                } catch { continue }
            }
        }
        onProgress(0.08, "Dosya listesi hazır · \(candidates.count) görsel bulundu")

        let sizeCounts = Dictionary(grouping: candidates.values, by: \.size).mapValues(\.count)
        let workItems = candidates.values.sorted { $0.url.path < $1.url.path }.map { candidate in
            ScanCandidate(url: candidate.url, size: candidate.size, modified: candidate.modified,
                          needsDigest: sizeCounts[candidate.size, default: 0] > 1)
        }
        var photos: [ScannedPhoto] = []
        var processed = 0
        let workerCount = min(4, max(1, ProcessInfo.processInfo.activeProcessorCount))
        try await withThrowingTaskGroup(of: ScannedPhoto?.self) { group in
            var nextIndex = 0
            for _ in 0..<min(workerCount, workItems.count) {
                let item = workItems[nextIndex]
                nextIndex += 1
                group.addTask { try makePhoto(item) }
            }
            while let photo = try await group.next() {
                processed += 1
                if let photo { photos.append(photo) }
                if processed.isMultiple(of: 64) || processed == workItems.count {
                    onProgress(0.08 + Double(processed) / Double(max(workItems.count, 1)) * 0.72,
                               "Görseller inceleniyor · \(processed) / \(workItems.count)")
                }
                if nextIndex < workItems.count {
                    let item = workItems[nextIndex]
                    nextIndex += 1
                    group.addTask { try makePhoto(item) }
                }
            }
        }

        photos.sort { $0.url.path < $1.url.path }
        let exactGroups = Dictionary(grouping: photos.filter { !$0.digest.isEmpty }, by: \.digest)
            .values.filter { $0.count > 1 }
            .map { DuplicateGroup(digest: "exact-\($0[0].digest)", photos: $0.sorted { $0.url.path < $1.url.path }, kind: .exact) }
        try Task.checkCancellation()
        onProgress(0.82, "Benzer kareler karşılaştırılıyor…")
        let similarGroups = try findVisualGroups(in: photos, tolerance: visualTolerance)
        try Task.checkCancellation()
        return (exactGroups + similarGroups).sorted {
            if $0.kind != $1.kind { return $0.kind == .exact }
            return $0.wastedBytes > $1.wastedBytes
        }
    }

    private static func findVisualGroups(in photos: [ScannedPhoto], tolerance: Int) throws -> [DuplicateGroup] {
        guard photos.count > 1 else { return [] }
        var parent = Array(photos.indices)
        func find(_ value: Int, _ parent: inout [Int]) -> Int {
            var node = value
            while parent[node] != node {
                parent[node] = parent[parent[node]]
                node = parent[node]
            }
            return node
        }

        // Collapse identical perceptual hashes first, then index pairs of bytes.
        // For a Hamming threshold of 6, at least two of the eight hash bytes match,
        // so this still finds every qualifying pair while avoiding huge one-byte buckets.
        let luminanceLimit = 16 + tolerance * 8
        var hashRepresentatives: [UInt64: [Int]] = [:]
        for index in photos.indices {
            let representatives = hashRepresentatives[photos[index].visualHash, default: []]
            if let representative = representatives.first(where: {
                abs(Int(photos[index].averageLuminance) - Int(photos[$0].averageLuminance)) <= luminanceLimit
            }) {
                let sameExactFile = !photos[index].digest.isEmpty && photos[index].digest == photos[representative].digest
                if !sameExactFile { parent[index] = representative }
            } else {
                hashRepresentatives[photos[index].visualHash, default: []].append(index)
            }
        }
        var buckets: [UInt32: [Int]] = [:]
        for index in hashRepresentatives.values.flatMap({ $0 }) {
            let hash = photos[index].visualHash
            for leftByte in 0..<7 {
                for rightByte in (leftByte + 1)..<8 {
                    let left = UInt32((hash >> (leftByte * 8)) & 0xff)
                    let right = UInt32((hash >> (rightByte * 8)) & 0xff)
                    let positions = UInt32(leftByte << 4 | rightByte) << 16
                    buckets[positions | (left << 8) | right, default: []].append(index)
                }
            }
        }

        var compared = Set<UInt64>()
        var pairCount = 0
        for indices in buckets.values where indices.count > 1 {
            for leftOffset in 0..<(indices.count - 1) {
                for rightOffset in (leftOffset + 1)..<indices.count {
                    pairCount += 1
                    if pairCount.isMultiple(of: 1024) { try Task.checkCancellation() }
                    let left = indices[leftOffset]
                    let right = indices[rightOffset]
                    let key = UInt64(min(left, right)) << 32 | UInt64(max(left, right))
                    guard compared.insert(key).inserted else { continue }
                    let a = photos[left]
                    let b = photos[right]
                    // Exact copies already have their own group. Keep visual groups for
                    // different encodings or changed versions of a photograph.
                    guard !(a.digest.isEmpty == false && a.digest == b.digest),
                          hammingDistance(a.visualHash, b.visualHash) <= tolerance,
                          abs(Int(a.averageLuminance) - Int(b.averageLuminance)) <= luminanceLimit else { continue }
                    let rootA = find(left, &parent)
                    let rootB = find(right, &parent)
                    if rootA != rootB { parent[rootB] = rootA }
                }
            }
        }

        let clusters = Dictionary(grouping: photos.indices, by: { find($0, &parent) })
        return clusters.values.filter { $0.count > 1 }.map { indices in
            let members = indices.map { photos[$0] }.sorted { $0.url.path < $1.url.path }
            let id = "similar-" + UUID().uuidString
            return DuplicateGroup(digest: id, photos: members, kind: .visuallySimilar)
        }
    }

    private static func differenceHash(_ url: URL) throws -> (hash: UInt64, averageLuminance: UInt8, width: Int?, height: Int?) {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let thumbnail = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: 128
              ] as CFDictionary) else { throw ScanError.unreadableImage }

        let width = 9
        let height = 8
        var pixels = [UInt8](repeating: 0, count: width * height)
        let colorSpace = CGColorSpaceCreateDeviceGray()
        guard let context = CGContext(data: &pixels, width: width, height: height, bitsPerComponent: 8,
                                      bytesPerRow: width, space: colorSpace, bitmapInfo: CGImageAlphaInfo.none.rawValue) else {
            throw ScanError.unreadableImage
        }
        context.interpolationQuality = .high
        context.draw(thumbnail, in: CGRect(x: 0, y: 0, width: width, height: height))
        var hash: UInt64 = 0
        var bit = 0
        for y in 0..<height {
            for x in 0..<width - 1 {
                if pixels[y * width + x] > pixels[y * width + x + 1] { hash |= UInt64(1) << bit }
                bit += 1
            }
        }
        let averageLuminance = UInt8(pixels.reduce(0) { $0 + Int($1) } / pixels.count)
        let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
        let pixelWidth = properties?[kCGImagePropertyPixelWidth] as? Int
        let pixelHeight = properties?[kCGImagePropertyPixelHeight] as? Int
        return (hash, averageLuminance, pixelWidth, pixelHeight)
    }

    private static func hammingDistance(_ lhs: UInt64, _ rhs: UInt64) -> Int {
        (lhs ^ rhs).nonzeroBitCount
    }

    private static func isImageURL(_ url: URL) -> Bool {
        let ext = url.pathExtension.lowercased()
        if rawExtensions.contains(ext) || commonImageExtensions.contains(ext) { return true }
        guard let type = UTType(filenameExtension: ext) else { return false }
        return type.conforms(to: .image)
    }

    private static func makePhoto(_ candidate: ScanCandidate) throws -> ScannedPhoto? {
        try Task.checkCancellation()
        guard let preview = try? differenceHash(candidate.url) else { return nil }
        let digest = candidate.needsDigest ? (try? sha256(candidate.url)) ?? "" : ""
        return ScannedPhoto(
            id: candidate.url,
            url: candidate.url,
            size: candidate.size,
            digest: digest,
            visualHash: preview.hash,
            averageLuminance: preview.averageLuminance,
            pixelWidth: preview.width,
            pixelHeight: preview.height,
            modified: candidate.modified
        )
    }

    private struct ScanCandidate: Sendable {
        let url: URL
        let size: Int64
        let modified: Date?
        var needsDigest = false
    }

    private static func sha256(_ url: URL) throws -> String {
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        var hasher = SHA256()
        while true {
            let chunk = try handle.read(upToCount: 1_048_576) ?? Data()
            if chunk.isEmpty { break }
            hasher.update(data: chunk)
        }
        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }

    private enum ScanError: Error {
        case unreadableImage
    }
}
