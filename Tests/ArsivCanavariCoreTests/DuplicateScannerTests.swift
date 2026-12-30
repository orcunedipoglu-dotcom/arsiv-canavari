import CoreGraphics
import ImageIO
import XCTest
@testable import ArsivCanavariCore

final class DuplicateScannerTests: XCTestCase {
    func testScanHistoryPersistsRecentRecordsAndCanBeCleared() throws {
        let folder = try makeFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let historyURL = folder.appendingPathComponent("state/scan-history.json")
        let records = (0..<35).map { index in
            ScanHistoryRecord(
                completedAt: Date(timeIntervalSince1970: TimeInterval(index)),
                rootPaths: ["/photos/\(index)"],
                exactGroupCount: index,
                visuallySimilarGroupCount: index + 1
            )
        }

        try ScanHistoryStore.save(records, to: historyURL)
        let loaded = ScanHistoryStore.load(from: historyURL)

        XCTAssertEqual(loaded.count, ScanHistoryStore.maximumRecords)
        XCTAssertEqual(loaded.first?.exactGroupCount, 34)
        XCTAssertEqual(loaded.last?.exactGroupCount, 5)
        XCTAssertEqual(loaded.first?.rootPaths, ["/photos/34"])

        try ScanHistoryStore.save([], to: historyURL)
        XCTAssertTrue(ScanHistoryStore.load(from: historyURL).isEmpty)
    }

    func testFindsByteIdenticalCopiesByContent() async throws {
        let folder = try makeFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let original = folder.appendingPathComponent("original.png")
        let copy = folder.appendingPathComponent("renamed-copy.png")
        try writeImage(patternedImage(), to: original, type: "public.png")
        try FileManager.default.copyItem(at: original, to: copy)

        let groups = try await DuplicateScanner.scan([folder], visualTolerance: 6)

        XCTAssertEqual(groups.filter { $0.kind == .exact }.count, 1)
        XCTAssertFalse(groups.contains { $0.kind == .visuallySimilar })
        XCTAssertEqual(groups.first?.photos.count, 2)
    }

    func testGroupsSameImageAcrossPNGAndJPEG() async throws {
        let folder = try makeFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        try writeImage(patternedImage(), to: folder.appendingPathComponent("frame.png"), type: "public.png")
        try writeImage(patternedImage(), to: folder.appendingPathComponent("frame-export.jpg"), type: "public.jpeg")

        let groups = try await DuplicateScanner.scan([folder], visualTolerance: 6)

        let visualGroup = try XCTUnwrap(groups.first { $0.kind == .visuallySimilar })
        XCTAssertEqual(Set(visualGroup.photos.map(\.formatName)), Set(["PNG", "JPG"]))
        XCTAssertTrue(visualGroup.photos.allSatisfy { $0.dimensions != nil })
    }

    func testFindsDuplicatesAcrossSelectedFolders() async throws {
        let root = try makeFolder()
        defer { try? FileManager.default.removeItem(at: root) }
        let firstFolder = root.appendingPathComponent("Camera A", isDirectory: true)
        let secondFolder = root.appendingPathComponent("Camera B", isDirectory: true)
        try FileManager.default.createDirectory(at: firstFolder, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: secondFolder, withIntermediateDirectories: true)
        try writeImage(patternedImage(), to: firstFolder.appendingPathComponent("one.png"), type: "public.png")
        try writeImage(patternedImage(), to: secondFolder.appendingPathComponent("two.png"), type: "public.png")

        let groups = try await DuplicateScanner.scan([firstFolder, secondFolder], visualTolerance: 6)

        let exactGroup = try XCTUnwrap(groups.first { $0.kind == .exact })
        XCTAssertEqual(exactGroup.photos.count, 2)
    }

    func testScanSkipsImageSymlinksThatPointOutsideSelectedLibrary() async throws {
        let fixture = try makeFolder()
        defer { try? FileManager.default.removeItem(at: fixture) }
        let selected = fixture.appendingPathComponent("selected", isDirectory: true)
        let outside = fixture.appendingPathComponent("outside", isDirectory: true)
        try FileManager.default.createDirectory(at: selected, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: outside, withIntermediateDirectories: true)
        let image = patternedImage()
        try writeImage(image, to: selected.appendingPathComponent("first.png"), type: "public.png")
        try writeImage(image, to: selected.appendingPathComponent("second.png"), type: "public.png")
        let outsideImage = outside.appendingPathComponent("outside.png")
        try writeImage(image, to: outsideImage, type: "public.png")
        try FileManager.default.createSymbolicLink(
            at: selected.appendingPathComponent("linked.png"),
            withDestinationURL: outsideImage
        )

        let groups = try await DuplicateScanner.scan([selected], visualTolerance: 6)

        let exactGroup = try XCTUnwrap(groups.first { $0.kind == .exact })
        XCTAssertEqual(exactGroup.photos.count, 2)
        XCTAssertFalse(exactGroup.photos.contains { $0.name == "linked.png" })
    }

    func testFileOperationSafetyRejectsSameSizeReplacementAndSymlink() async throws {
        let folder = try makeFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let first = folder.appendingPathComponent("first.png")
        let second = folder.appendingPathComponent("second.png")
        try writeImage(patternedImage(), to: first, type: "public.png")
        try FileManager.default.copyItem(at: first, to: second)
        let knownDate = Date(timeIntervalSince1970: 1_700_000_000)
        try FileManager.default.setAttributes([.modificationDate: knownDate], ofItemAtPath: first.path)
        try FileManager.default.setAttributes([.modificationDate: knownDate], ofItemAtPath: second.path)
        let groups = try await DuplicateScanner.scan([folder], visualTolerance: 6)
        let photo = try XCTUnwrap(groups.first { $0.kind == .exact }?.photos.first { $0.name == "first.png" })
        XCTAssertTrue(FileOperationSafety.isCurrent(photo))

        let originalDate = try XCTUnwrap(photo.modified)
        var replacement = try Data(contentsOf: first)
        replacement[replacement.count / 2] ^= 0xff
        try FileManager.default.removeItem(at: first)
        try replacement.write(to: first)
        try FileManager.default.setAttributes([.modificationDate: originalDate], ofItemAtPath: first.path)

        let values = try first.resourceValues(forKeys: [.fileSizeKey, .contentModificationDateKey])
        XCTAssertEqual(values.fileSize, Int(photo.size))
        XCTAssertEqual(values.contentModificationDate, photo.modified)
        XCTAssertFalse(FileOperationSafety.isCurrent(photo))

        try FileManager.default.removeItem(at: first)
        try FileManager.default.createSymbolicLink(at: first, withDestinationURL: second)
        XCTAssertFalse(FileOperationSafety.isCurrent(photo))
    }

    func testFileOperationSafetyRejectsReplacedParentSymlink() async throws {
        let fixture = try makeFolder()
        defer { try? FileManager.default.removeItem(at: fixture) }
        let selected = fixture.appendingPathComponent("selected", isDirectory: true)
        let replacement = fixture.appendingPathComponent("replacement", isDirectory: true)
        let archived = fixture.appendingPathComponent("archived", isDirectory: true)
        try FileManager.default.createDirectory(at: selected, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: replacement, withIntermediateDirectories: true)
        let image = patternedImage()
        try writeImage(image, to: selected.appendingPathComponent("first.png"), type: "public.png")
        try writeImage(image, to: selected.appendingPathComponent("second.png"), type: "public.png")
        try writeImage(image, to: replacement.appendingPathComponent("first.png"), type: "public.png")
        try writeImage(image, to: replacement.appendingPathComponent("second.png"), type: "public.png")
        let groups = try await DuplicateScanner.scan([selected], visualTolerance: 6)
        let photo = try XCTUnwrap(groups.first { $0.kind == .exact }?.photos.first)
        XCTAssertTrue(FileOperationSafety.isCurrent(photo))

        try FileManager.default.moveItem(at: selected, to: archived)
        try FileManager.default.createSymbolicLink(at: selected, withDestinationURL: replacement)

        XCTAssertFalse(FileOperationSafety.isCurrent(photo))
    }

    func testFingerprintCacheRecoversFromCorruptDataAndRefreshes() async throws {
        let folder = try makeFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let cacheURL = folder.appendingPathComponent("state/fingerprint-cache.json")
        let first = folder.appendingPathComponent("first.png")
        let second = folder.appendingPathComponent("second.png")
        try writeImage(patternedImage(), to: first, type: "public.png")
        try FileManager.default.copyItem(at: first, to: second)
        try FileManager.default.createDirectory(at: cacheURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("broken cache".utf8).write(to: cacheURL)

        let firstScan = try await DuplicateScanner.scan([folder], visualTolerance: 6, fingerprintCacheURL: cacheURL)
        let secondScan = try await DuplicateScanner.scan([folder], visualTolerance: 6, fingerprintCacheURL: cacheURL)

        XCTAssertEqual(firstScan.filter { $0.kind == .exact }.first?.photos.count, 2)
        XCTAssertEqual(secondScan.filter { $0.kind == .exact }.first?.photos.count, 2)
        let cacheData = try Data(contentsOf: cacheURL)
        let cachedItems = try XCTUnwrap(JSONSerialization.jsonObject(with: cacheData) as? [[String: Any]])
        XCTAssertEqual(cachedItems.count, 2)
        XCTAssertTrue(cachedItems.allSatisfy { $0["visualHash"] != nil && $0["path"] != nil })
        XCTAssertTrue(cachedItems.allSatisfy { $0["preview"] == nil && $0["imageData"] == nil })

        try FileManager.default.removeItem(at: second)
        try writeImage(flatImage(gray: 131), to: second, type: "public.png")
        let changedScan = try await DuplicateScanner.scan([folder], visualTolerance: 6, fingerprintCacheURL: cacheURL)
        XCTAssertFalse(changedScan.contains { $0.kind == .exact })
    }

    func testDoesNotGroupBlackAndWhiteFlatImagesAsSimilar() async throws {
        let folder = try makeFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        try writeImage(flatImage(gray: 0), to: folder.appendingPathComponent("black.png"), type: "public.png")
        try writeImage(flatImage(gray: 255), to: folder.appendingPathComponent("white.png"), type: "public.png")

        let groups = try await DuplicateScanner.scan([folder], visualTolerance: 6)

        XCTAssertTrue(groups.isEmpty)
    }

    func testSelectsDuplicatesAcrossGroupsAndKeepsOnePhotoPerGroup() async throws {
        let folder = try makeFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let first = folder.appendingPathComponent("first.png")
        try writeImage(patternedImage(), to: first, type: "public.png")
        try FileManager.default.copyItem(at: first, to: folder.appendingPathComponent("first-copy-a.png"))
        try FileManager.default.copyItem(at: first, to: folder.appendingPathComponent("first-copy-b.png"))

        let second = folder.appendingPathComponent("second.png")
        try writeImage(flatImage(gray: 84), to: second, type: "public.png")
        try FileManager.default.copyItem(at: second, to: folder.appendingPathComponent("second-copy.png"))

        let groups = try await DuplicateScanner.scan([folder], visualTolerance: 6)
        let selection = DuplicateSelection.allDuplicates(in: groups)

        XCTAssertEqual(groups.filter { $0.kind == .exact }.count, 2)
        XCTAssertEqual(selection.count, 3)
        XCTAssertTrue(groups.allSatisfy { group in
            group.photos.contains { !selection.contains($0.url) }
        })
    }

    func testRemovingSelectedPhotosDropsGroupsWithoutDuplicates() async throws {
        let folder = try makeFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let original = folder.appendingPathComponent("original.png")
        try writeImage(patternedImage(), to: original, type: "public.png")
        try FileManager.default.copyItem(at: original, to: folder.appendingPathComponent("copy.png"))

        let groups = try await DuplicateScanner.scan([folder], visualTolerance: 6)
        let group = try XCTUnwrap(groups.first { $0.kind == .exact })
        let removedURL = try XCTUnwrap(group.photos.first?.url)

        XCTAssertNil(group.removingPhotos(at: [removedURL]))
    }

    func testBulkSelectionProtectsRAWByDefaultAndCanBeOverridden() async throws {
        let folder = try makeFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let raw = folder.appendingPathComponent("capture.nef")
        let layered = folder.appendingPathComponent("layered.psd")
        let compressed = folder.appendingPathComponent("export.jpg")
        try writeImage(patternedImage(), to: raw, type: "public.png")
        try FileManager.default.copyItem(at: raw, to: layered)
        try FileManager.default.copyItem(at: raw, to: compressed)

        let groups = try await DuplicateScanner.scan([folder], visualTolerance: 6)
        let protectedSelection = DuplicateSelection.allDuplicates(in: groups)
        let overrideSelection = DuplicateSelection.allDuplicates(in: groups, protectRAW: false)

        XCTAssertEqual(Set(protectedSelection.map(\.lastPathComponent)), ["export.jpg"])
        XCTAssertEqual(Set(overrideSelection.map(\.lastPathComponent)), ["capture.nef", "layered.psd"])
    }

    func testSelectsByExtensionAcrossGroupsAndKeepsOnePerGroup() async throws {
        let folder = try makeFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let raw = folder.appendingPathComponent("capture.nef")
        let firstJPEG = folder.appendingPathComponent("export-a.jpg")
        let secondJPEG = folder.appendingPathComponent("export-b.jpg")
        try writeImage(patternedImage(), to: raw, type: "public.png")
        try FileManager.default.copyItem(at: raw, to: firstJPEG)
        try FileManager.default.copyItem(at: raw, to: secondJPEG)

        let groups = try await DuplicateScanner.scan([folder], visualTolerance: 6)
        let selection = DuplicateSelection.byExtension("JPG", in: groups)

        XCTAssertEqual(Set(selection.map(\.lastPathComponent)), ["export-a.jpg", "export-b.jpg"])
        XCTAssertTrue(groups.allSatisfy { group in
            group.photos.contains { !selection.contains($0.url) }
        })
    }

    func testScansLargeDuplicateLibrary() async throws {
        let folder = try makeFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let fileCount = 10_000
        let source = folder.appendingPathComponent("source.png")
        try writeImage(patternedImage(), to: source, type: "public.png")
        for index in 0..<fileCount {
            let copy = folder.appendingPathComponent(String(format: "photo-%05d.png", index))
            try FileManager.default.copyItem(at: source, to: copy)
        }
        try FileManager.default.removeItem(at: source)

        let start = ProcessInfo.processInfo.systemUptime
        let groups = try await DuplicateScanner.scan([folder], visualTolerance: 6)
        let elapsed = ProcessInfo.processInfo.systemUptime - start
        let exactGroup = try XCTUnwrap(groups.first { $0.kind == .exact })

        XCTAssertEqual(groups.filter { $0.kind == .exact }.count, 1)
        XCTAssertEqual(exactGroup.photos.count, fileCount)
        XCTAssertFalse(groups.contains { $0.kind == .visuallySimilar })
        print(String(format: "Stress test: %d images, %.3f seconds, %.1f images/second", fileCount, elapsed, Double(fileCount) / elapsed))
    }

    func testRepeatedScansStayStableAndSkipCorruptImages() async throws {
        let folder = try makeFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let first = folder.appendingPathComponent("first.png")
        try writeImage(patternedImage(), to: first, type: "public.png")
        try FileManager.default.copyItem(at: first, to: folder.appendingPathComponent("first-copy-a.png"))
        try FileManager.default.copyItem(at: first, to: folder.appendingPathComponent("first-copy-b.png"))

        let second = folder.appendingPathComponent("second.png")
        try writeImage(flatImage(gray: 83), to: second, type: "public.png")
        try FileManager.default.copyItem(at: second, to: folder.appendingPathComponent("second-copy.png"))
        try Data([0, 1, 2, 3, 255]).write(to: folder.appendingPathComponent("broken.png"))

        var baseline: Set<String>?
        for _ in 0..<10 {
            let groups = try await DuplicateScanner.scan([folder], visualTolerance: 6)
            let signature = Set(groups.filter { $0.kind == .exact }.map { group in
                group.photos.map(\.name).sorted().joined(separator: "|")
            })
            XCTAssertEqual(signature.count, 2)
            XCTAssertEqual(groups.flatMap(\.photos).count, 5)
            if let baseline {
                XCTAssertEqual(signature, baseline)
            } else {
                baseline = signature
            }
        }
    }

    func testCancellingAnInFlightScanReturnsCancellation() async throws {
        let folder = try makeFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let source = folder.appendingPathComponent("source.png")
        try writeImage(patternedImage(), to: source, type: "public.png")
        for index in 0..<3_000 {
            try FileManager.default.copyItem(
                at: source,
                to: folder.appendingPathComponent(String(format: "photo-%05d.png", index))
            )
        }
        try FileManager.default.removeItem(at: source)

        let scanTask = Task.detached {
            try await DuplicateScanner.scan([folder], visualTolerance: 6)
        }
        try await Task.sleep(for: .milliseconds(10))
        scanTask.cancel()

        do {
            _ = try await scanTask.value
            XCTFail("Cancelled scan returned results instead of CancellationError")
        } catch is CancellationError {
            XCTAssertTrue(scanTask.isCancelled)
        }
    }

    private func makeFolder() throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("ArsivCanavariTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    private func patternedImage() -> CGImage {
        let width = 192
        let height = 128
        let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8,
                                bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        context.setFillColor(CGColor(red: 0.95, green: 0.62, blue: 0.16, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        context.setFillColor(CGColor(red: 0.16, green: 0.10, blue: 0.25, alpha: 1))
        context.fill(CGRect(x: 18, y: 20, width: 65, height: 78))
        context.setFillColor(CGColor(red: 0.98, green: 0.88, blue: 0.66, alpha: 1))
        context.fillEllipse(in: CGRect(x: 108, y: 30, width: 22, height: 22))
        context.fillEllipse(in: CGRect(x: 148, y: 30, width: 22, height: 22))
        context.setFillColor(CGColor(red: 0.95, green: 0.31, blue: 0.22, alpha: 1))
        for x in stride(from: 102, to: 178, by: 18) {
            context.fill(CGRect(x: x, y: 76, width: 10, height: 28))
        }
        return context.makeImage()!
    }

    private func flatImage(gray: CGFloat) -> CGImage {
        let context = CGContext(data: nil, width: 160, height: 120, bitsPerComponent: 8,
                                bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        context.setFillColor(CGColor(gray: gray / 255, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: 160, height: 120))
        return context.makeImage()!
    }

    private func writeImage(_ image: CGImage, to url: URL, type: String) throws {
        guard let destination = CGImageDestinationCreateWithURL(url as CFURL, type as CFString, 1, nil) else {
            throw CocoaError(.fileWriteUnknown)
        }
        CGImageDestinationAddImage(destination, image, nil)
        guard CGImageDestinationFinalize(destination) else { throw CocoaError(.fileWriteUnknown) }
    }
}
