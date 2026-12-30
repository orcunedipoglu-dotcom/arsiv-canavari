import AppKit
import ImageIO
import Observation
import ArsivCanavariCore
import SwiftUI

private enum ResultSortOrder: String, CaseIterable, Identifiable {
    case newestFirst
    case oldestFirst
    case largestFirst
    case smallestFirst

    var id: String { rawValue }

    var title: String {
        switch self {
        case .newestFirst: "Yeniden eskiye"
        case .oldestFirst: "Eskiden yeniye"
        case .largestFirst: "Boyut: büyükten küçüğe"
        case .smallestFirst: "Boyut: küçükten büyüğe"
        }
    }
}

enum AppLocalization {
    static func string(_ key: String, localeIdentifier: String) -> String {
        guard localeIdentifier.lowercased().hasPrefix("en"),
              let localizationURL = Bundle.main.url(forResource: "en", withExtension: "lproj"),
              let localizationBundle = Bundle(url: localizationURL) else { return key }
        return localizationBundle.localizedString(forKey: key, value: key, table: nil)
    }

    static func formatted(_ key: String, localeIdentifier: String, arguments: [CVarArg]) -> String {
        let locale = Locale(identifier: localeIdentifier)
        return String(format: string(key, localeIdentifier: localeIdentifier), locale: locale, arguments: arguments)
    }
}

@MainActor
@Observable final class LibraryModel {
    var roots: [URL] = []
    var groups: [DuplicateGroup] = []
    var selectedGroupID: String?
    var selectedURLs: Set<URL> = []
    var state: ScanState = .idle
    var status = "Bir klasör seçerek başlayın"
    var history: [ScanHistoryRecord] = []
    var visualTolerance = 6
    var progress = 0.0
    @ObservationIgnored private var scanTask: Task<Void, Never>?
    @ObservationIgnored private var scanGeneration = UUID()

    init() {
        history = ScanHistoryStore.load(from: Self.historyURL)
    }

    private static var historyURL: URL {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        return support.appendingPathComponent("ArsivCanavari/scan-history.json")
    }

    private static var fingerprintCacheURL: URL {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        return support.appendingPathComponent("ArsivCanavari/fingerprint-cache.json")
    }

    private func saveHistory() {
        do {
            try ScanHistoryStore.save(history, to: Self.historyURL)
        } catch {
            status = "Tarama geçmişi kaydedilemedi: \(error.localizedDescription)"
        }
    }

    func clearHistory() {
        history = []
        saveHistory()
    }

    func reopen(_ record: ScanHistoryRecord) {
        roots = record.rootPaths.map { URL(fileURLWithPath: $0, isDirectory: true) }
        scan()
    }

    var selectedBytes: Int64 {
        selectedURLs.reduce(0) { total, url in
            total + (groups.lazy.flatMap(\.photos).first { $0.url == url }?.size ?? 0)
        }
    }

    var selectedProtectedSourceCount: Int {
        selectedURLs.filter(PhotoFileFormat.isProtectedSource).count
    }

    func chooseFolder(localeIdentifier: String) {
        let panel = NSOpenPanel()
        panel.title = AppLocalization.string("Taranacak klasörleri seç", localeIdentifier: localeIdentifier)
        panel.prompt = AppLocalization.string("Klasörleri Tara", localeIdentifier: localeIdentifier)
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = true
        guard panel.runModal() == .OK, !panel.urls.isEmpty else { return }
        roots = panel.urls
        scan()
    }

    func scan() {
        guard !roots.isEmpty else { return }
        scanTask?.cancel()
        let generation = UUID()
        scanGeneration = generation
        let scanRoots = roots
        let threshold = visualTolerance
        state = .scanning
        progress = 0
        groups = []
        selectedURLs = []
        selectedGroupID = nil
        status = "Klasör taranıyor…"
        let progressModel = self
        scanTask = Task.detached(priority: .userInitiated) { [weak self, progressModel, generation] in
            do {
                let result = try await DuplicateScanner.scan(
                    scanRoots,
                    visualTolerance: threshold,
                    fingerprintCacheURL: Self.fingerprintCacheURL
                ) { value, phase in
                    Task { @MainActor [progressModel, generation] in
                        guard progressModel.scanGeneration == generation,
                              progressModel.state == .scanning,
                              value >= progressModel.progress else { return }
                        progressModel.progress = value
                        progressModel.status = phase
                    }
                }
                await MainActor.run {
                    guard self?.scanGeneration == generation else { return }
                    self?.groups = result
                    let initialKind: DuplicateGroup.Kind = result.contains { $0.kind == .exact } || result.isEmpty
                        ? .exact
                        : .visuallySimilar
                    self?.selectedGroupID = result.first { $0.kind == initialKind }?.id
                    self?.state = .complete
                    self?.progress = 1
                    self?.status = result.isEmpty ? "Kopya bulunmadı" : "\(result.count) kopya grubu bulundu"
                    let record = ScanHistoryRecord(
                        rootPaths: scanRoots.map(\.path),
                        exactGroupCount: result.filter { $0.kind == .exact }.count,
                        visuallySimilarGroupCount: result.filter { $0.kind == .visuallySimilar }.count
                    )
                    progressModel.history.insert(record, at: 0)
                    progressModel.history = Array(progressModel.history.prefix(ScanHistoryStore.maximumRecords))
                    progressModel.saveHistory()
                    self?.scanTask = nil
                }
            } catch is CancellationError {
                await MainActor.run {
                    guard self?.scanGeneration == generation else { return }
                    self?.state = .cancelled
                    self?.status = "Tarama durduruldu"
                    self?.scanTask = nil
                }
            } catch {
                await MainActor.run {
                    guard self?.scanGeneration == generation else { return }
                    self?.state = .failed(error.localizedDescription)
                    self?.status = "Tarama tamamlanamadı"
                    self?.scanTask = nil
                }
            }
        }
    }

    func cancelScan() {
        scanGeneration = UUID()
        scanTask?.cancel()
        scanTask = nil
        state = .cancelled
        status = "Tarama durduruldu"
    }

    func toggle(_ url: URL, in group: DuplicateGroup) {
        if selectedURLs.contains(url) {
            selectedURLs.remove(url)
        } else {
            let movingCount = group.photos.filter { selectedURLs.contains($0.url) }.count
            guard movingCount < group.photos.count - 1 else { return }
            selectedURLs.insert(url)
        }
    }

    func willKeep(_ url: URL, in group: DuplicateGroup) -> Bool {
        !selectedURLs.contains(url) && group.photos.filter { !selectedURLs.contains($0.url) }.count == 1
    }

    func selectAllDuplicates(protectRAW: Bool) {
        selectedURLs = DuplicateSelection.allDuplicates(in: groups, protectRAW: protectRAW)
    }

    func selectExactDuplicates(protectRAW: Bool) {
        selectedURLs = DuplicateSelection.allDuplicates(
            in: groups.filter { $0.kind == .exact },
            protectRAW: protectRAW
        )
    }

    func selectDuplicates(fileExtension: String) {
        selectedURLs = DuplicateSelection.byExtension(fileExtension, in: groups)
    }

    func selectFirstVisibleGroup(kind: DuplicateGroup.Kind?) {
        selectedGroupID = groups.first { kind == nil || $0.kind == kind }?.id
    }

    private func applyCompletedRemoval(
        _ removedURLs: Set<URL>,
        selectedKind: DuplicateGroup.Kind?,
        operation: String,
        localeIdentifier: String
    ) {
        guard !removedURLs.isEmpty else { return }
        let sizes = Dictionary(groups.flatMap(\.photos).map { ($0.url, $0.size) }, uniquingKeysWith: { first, _ in first })
        let movedBytes = removedURLs.reduce(Int64(0)) { $0 + (sizes[$1] ?? 0) }
        groups = groups.compactMap { $0.removingPhotos(at: removedURLs) }
        selectedURLs.subtract(removedURLs)
        if !groups.contains(where: { $0.id == selectedGroupID }) {
            selectFirstVisibleGroup(kind: selectedKind)
        }
        let amount = ByteCountFormatter.string(fromByteCount: movedBytes, countStyle: .file)
        let message = operation == "trash"
            ? "Çöp Sepeti'ne taşındı · %lld dosya · %@ Çöp Sepeti boşaltılınca açılır"
            : "Taşıma tamamlandı · %lld dosya · %@ taşındı"
        status = AppLocalization.formatted(message, localeIdentifier: localeIdentifier,
                                           arguments: [removedURLs.count as CVarArg, amount as CVarArg])
    }

    private func currentSelectedURLs() -> Set<URL> {
        let photos = Dictionary(groups.flatMap(\.photos).map { ($0.url, $0) }, uniquingKeysWith: { first, _ in first })
        return Set(selectedURLs.filter { url in
            guard let photo = photos[url] else { return false }
            return FileOperationSafety.isCurrent(photo)
        })
    }

    private func reportSkippedChangedFiles(_ count: Int, localeIdentifier: String) {
        guard count > 0 else { return }
        status += " · " + AppLocalization.formatted(
            "Güvenlik için %lld değişen dosya atlandı; yeniden tara",
            localeIdentifier: localeIdentifier,
            arguments: [count as CVarArg]
        )
    }

    func moveSelected(selectedKind: DuplicateGroup.Kind?, localeIdentifier: String) {
        guard !selectedURLs.isEmpty else { return }
        let panel = NSOpenPanel()
        panel.title = AppLocalization.string("İnceleme klasörünü seç", localeIdentifier: localeIdentifier)
        panel.prompt = AppLocalization.string("Seçilenleri Taşı", localeIdentifier: localeIdentifier)
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let destination = panel.url else { return }
        var movedURLs = Set<URL>()
        var changedDuringMove = Set<URL>()
        var skippedCount = 0
        do {
            let reviewFolder = destination.appendingPathComponent("Arşiv Canavarı İnceleme", isDirectory: true)
            try FileManager.default.createDirectory(at: reviewFolder, withIntermediateDirectories: true)
            let requestedURLs = selectedURLs
            let safeURLs = currentSelectedURLs()
            skippedCount = requestedURLs.subtracting(safeURLs).count
            selectedURLs = safeURLs
            guard !safeURLs.isEmpty else {
                status = "Dosyalar tarama sonrasında değişti veya bulunamadı; işlem yapılmadı. Yeniden tara."
                return
            }
            let photos = Dictionary(groups.flatMap(\.photos).map { ($0.url, $0) }, uniquingKeysWith: { first, _ in first })
            for source in safeURLs {
                guard let photo = photos[source], FileOperationSafety.isCurrent(photo) else {
                    changedDuringMove.insert(source)
                    continue
                }
                var target = reviewFolder.appendingPathComponent(source.lastPathComponent)
                if FileManager.default.fileExists(atPath: target.path) {
                    let stem = source.deletingPathExtension().lastPathComponent
                    let ext = source.pathExtension
                    target = reviewFolder.appendingPathComponent("\(stem)-\(UUID().uuidString.prefix(6)).\(ext)")
                }
                try FileManager.default.moveItem(at: source, to: target)
                movedURLs.insert(source)
            }
            applyCompletedRemoval(movedURLs, selectedKind: selectedKind, operation: "move", localeIdentifier: localeIdentifier)
            selectedURLs.subtract(changedDuringMove)
            reportSkippedChangedFiles(skippedCount + changedDuringMove.count, localeIdentifier: localeIdentifier)
        } catch {
            applyCompletedRemoval(movedURLs, selectedKind: selectedKind, operation: "move", localeIdentifier: localeIdentifier)
            selectedURLs.subtract(changedDuringMove)
            reportSkippedChangedFiles(skippedCount + changedDuringMove.count, localeIdentifier: localeIdentifier)
            if movedURLs.isEmpty {
                status = "Taşıma hatası: \(error.localizedDescription)"
            } else {
                status += " · " + AppLocalization.formatted("Taşıma hatası: %@", localeIdentifier: localeIdentifier,
                                                            arguments: [error.localizedDescription as CVarArg])
            }
        }
    }

    func trashSelected(selectedKind: DuplicateGroup.Kind?, localeIdentifier: String) {
        guard !selectedURLs.isEmpty else { return }
        var trashedURLs = Set<URL>()
        var changedBeforeTrash = Set<URL>()
        var skippedCount = 0
        do {
            let requestedURLs = selectedURLs
            let safeURLs = currentSelectedURLs()
            skippedCount = requestedURLs.subtracting(safeURLs).count
            selectedURLs = safeURLs
            guard !safeURLs.isEmpty else {
                status = "Dosyalar tarama sonrasında değişti veya bulunamadı; işlem yapılmadı. Yeniden tara."
                return
            }
            let photos = Dictionary(groups.flatMap(\.photos).map { ($0.url, $0) }, uniquingKeysWith: { first, _ in first })
            for source in safeURLs {
                guard let photo = photos[source], FileOperationSafety.isCurrent(photo) else {
                    changedBeforeTrash.insert(source)
                    continue
                }
                try FileManager.default.trashItem(at: source, resultingItemURL: nil)
                trashedURLs.insert(source)
            }
            applyCompletedRemoval(trashedURLs, selectedKind: selectedKind, operation: "trash", localeIdentifier: localeIdentifier)
            selectedURLs.subtract(changedBeforeTrash)
            reportSkippedChangedFiles(skippedCount + changedBeforeTrash.count, localeIdentifier: localeIdentifier)
        } catch {
            applyCompletedRemoval(trashedURLs, selectedKind: selectedKind, operation: "trash", localeIdentifier: localeIdentifier)
            selectedURLs.subtract(changedBeforeTrash)
            reportSkippedChangedFiles(skippedCount + changedBeforeTrash.count, localeIdentifier: localeIdentifier)
            if trashedURLs.isEmpty {
                status = "Çöp Sepeti işlemi tamamlanamadı: \(error.localizedDescription)"
            } else {
                status += " · " + AppLocalization.formatted("Çöp Sepeti işlemi tamamlanamadı: %@", localeIdentifier: localeIdentifier,
                                                            arguments: [error.localizedDescription as CVarArg])
            }
        }
    }
}

struct ContentView: View {
    @State private var model = LibraryModel()
    @State private var selectedKind: DuplicateGroup.Kind? = .exact
    @State private var showTrashConfirmation = false
    @State private var showSettings = false
    @State private var showHistory = false
    @AppStorage("protectRAWInBulkSelection") private var protectRAWInBulkSelection = true
    @AppStorage("resultSortOrder") private var resultSortOrderRaw = ResultSortOrder.newestFirst.rawValue
    @AppStorage("interfaceLanguage") private var interfaceLanguage = "system"
    private let ink = Color(red: 0.08, green: 0.09, blue: 0.12)
    private let panel = Color(red: 0.12, green: 0.13, blue: 0.17)
    private let accent = Color(red: 0.94, green: 0.47, blue: 0.25)

    private var visibleGroups: [DuplicateGroup] {
        guard let selectedKind else { return model.groups }
        return model.groups.filter { $0.kind == selectedKind }
    }

    private var selectedVisibleGroup: DuplicateGroup? {
        visibleGroups.first { $0.id == model.selectedGroupID }
    }

    private var foundExtensions: [String] {
        Set(model.groups.flatMap(\.photos).map { $0.url.pathExtension.uppercased() }.filter { !$0.isEmpty })
            .sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }

    private var rootSummary: String {
        guard !model.roots.isEmpty else {
            return AppLocalization.string("Henüz klasör seçilmedi", localeIdentifier: appLocale.identifier)
        }
        let names = model.roots.prefix(2).map(\.lastPathComponent).joined(separator: ", ")
            + (model.roots.count > 2 ? "…" : "")
        return AppLocalization.formatted("%lld klasör · %@", localeIdentifier: appLocale.identifier,
                                         arguments: [model.roots.count as CVarArg, names as CVarArg])
    }

    private var resultSortOrder: ResultSortOrder {
        ResultSortOrder(rawValue: resultSortOrderRaw) ?? .newestFirst
    }

    private var appLocale: Locale {
        let identifier = interfaceLanguage == "system"
            ? (Locale.preferredLanguages.first ?? "tr")
            : interfaceLanguage
        return Locale(identifier: identifier)
    }

    private var trashConfirmationTitle: String {
        if model.selectedProtectedSourceCount > 0 {
            return AppLocalization.string("RAW veya PSD dosyaları da Çöp Sepeti'ne taşınsın mı?", localeIdentifier: appLocale.identifier)
        }
        return AppLocalization.formatted("%lld dosya Çöp Sepeti'ne taşınsın mı?", localeIdentifier: appLocale.identifier,
                                         arguments: [model.selectedURLs.count as CVarArg])
    }

    private func localizedStatus(_ status: String) -> String {
        let localeIdentifier = appLocale.identifier
        guard localeIdentifier.lowercased().hasPrefix("en") else { return status }

        if status.hasPrefix("Görseller inceleniyor · ") {
            let counts = status.split(whereSeparator: { !$0.isNumber }).compactMap { Int($0) }
            if counts.count >= 2 {
                return AppLocalization.formatted("Görseller inceleniyor · %lld / %lld", localeIdentifier: localeIdentifier,
                                                 arguments: [counts[0] as CVarArg, counts[1] as CVarArg])
            }
        }
        if status.hasSuffix(" kopya grubu bulundu"),
           let count = Int(status.split(separator: " ").first ?? "") {
            return AppLocalization.formatted("%lld kopya grubu bulundu", localeIdentifier: localeIdentifier,
                                             arguments: [count as CVarArg])
        }
        if status.hasSuffix(" dosya işlendi · sonuçlar güncellendi"),
           let count = Int(status.split(separator: " ").first ?? "") {
            return AppLocalization.formatted("%lld dosya işlendi · sonuçlar güncellendi", localeIdentifier: localeIdentifier,
                                             arguments: [count as CVarArg])
        }
        if status.hasPrefix("Taşıma hatası: ") {
            return AppLocalization.formatted("Taşıma hatası: %@", localeIdentifier: localeIdentifier,
                                             arguments: [String(status.dropFirst("Taşıma hatası: ".count)) as CVarArg])
        }
        if status.hasPrefix("Çöp Sepeti işlemi tamamlanamadı: ") {
            return AppLocalization.formatted("Çöp Sepeti işlemi tamamlanamadı: %@", localeIdentifier: localeIdentifier,
                                             arguments: [String(status.dropFirst("Çöp Sepeti işlemi tamamlanamadı: ".count)) as CVarArg])
        }
        return AppLocalization.string(status, localeIdentifier: localeIdentifier)
    }

    private func sortedGroups(_ groups: [DuplicateGroup]) -> [DuplicateGroup] {
        groups.sorted { lhs, rhs in
            let ordered: Bool
            switch resultSortOrder {
            case .newestFirst:
                ordered = (latestDate(lhs) ?? .distantPast) > (latestDate(rhs) ?? .distantPast)
            case .oldestFirst:
                ordered = (earliestDate(lhs) ?? .distantFuture) < (earliestDate(rhs) ?? .distantFuture)
            case .largestFirst:
                ordered = displaySize(lhs) > displaySize(rhs)
            case .smallestFirst:
                ordered = displaySize(lhs) < displaySize(rhs)
            }
            if ordered { return true }
            let sameValue: Bool
            switch resultSortOrder {
            case .newestFirst: sameValue = latestDate(lhs) == latestDate(rhs)
            case .oldestFirst: sameValue = earliestDate(lhs) == earliestDate(rhs)
            case .largestFirst, .smallestFirst: sameValue = displaySize(lhs) == displaySize(rhs)
            }
            return sameValue && lhs.id < rhs.id
        }
    }

    private func sortedPhotos(in group: DuplicateGroup) -> [ScannedPhoto] {
        group.photos.sorted { lhs, rhs in
            let ordered: Bool
            switch resultSortOrder {
            case .newestFirst:
                ordered = (lhs.modified ?? .distantPast) > (rhs.modified ?? .distantPast)
            case .oldestFirst:
                ordered = (lhs.modified ?? .distantFuture) < (rhs.modified ?? .distantFuture)
            case .largestFirst:
                ordered = lhs.size > rhs.size
            case .smallestFirst:
                ordered = lhs.size < rhs.size
            }
            if ordered { return true }
            let sameValue: Bool
            switch resultSortOrder {
            case .newestFirst, .oldestFirst: sameValue = lhs.modified == rhs.modified
            case .largestFirst, .smallestFirst: sameValue = lhs.size == rhs.size
            }
            return sameValue && lhs.url.path < rhs.url.path
        }
    }

    private func latestDate(_ group: DuplicateGroup) -> Date? {
        group.photos.compactMap(\.modified).max()
    }

    private func earliestDate(_ group: DuplicateGroup) -> Date? {
        group.photos.compactMap(\.modified).min()
    }

    private func displaySize(_ group: DuplicateGroup) -> Int64 {
        group.kind == .exact ? group.wastedBytes : group.totalBytes
    }

    private var toleranceLabel: String {
        switch model.visualTolerance {
        case ...4: return "Sıkı"
        case 5...6: return "Dengeli"
        default: return "Geniş"
        }
    }

    var body: some View {
        HStack(spacing: 0) {
            sidebar
            VStack(spacing: 0) {
                topBar
                if model.groups.isEmpty {
                    if model.state == .scanning { scanningState } else { emptyState }
                } else {
                    resultsView
                }
                bottomBar
            }
        }
        .frame(minWidth: 1040, minHeight: 680)
        .background(ink)
        .preferredColorScheme(.dark)
        .environment(\.locale, appLocale)
        .onChange(of: model.state) { _, newState in
            guard newState == .complete else { return }
            if model.groups.contains(where: { $0.kind == .exact }) {
                selectedKind = .exact
            } else if model.groups.contains(where: { $0.kind == .visuallySimilar }) {
                selectedKind = .visuallySimilar
            } else {
                selectedKind = .exact
            }
        }
        .confirmationDialog(
            trashConfirmationTitle,
            isPresented: $showTrashConfirmation,
            titleVisibility: .visible
        ) {
            Button(AppLocalization.string(model.selectedProtectedSourceCount > 0 ? "RAW / PSD dosyalarını da Taşı" : "Çöp Sepeti'ne Taşı", localeIdentifier: appLocale.identifier), role: .destructive) {
                model.trashSelected(selectedKind: selectedKind, localeIdentifier: appLocale.identifier)
            }
            Button("Vazgeç", role: .cancel) {}
        } message: {
            if model.selectedProtectedSourceCount > 0 {
                Text(AppLocalization.formatted(
                    "Seçimde %lld RAW veya PSD dosyası var. RAW dosyaları sensör verisini, PSD dosyaları katmanları ve düzenleme payını koruyabilir. Devam edersen bu dosyalar macOS Çöp Sepeti'ne taşınır; oradan geri alabilirsin.",
                    localeIdentifier: appLocale.identifier,
                    arguments: [model.selectedProtectedSourceCount as CVarArg]
                ))
            } else {
                Text("Dosyalar Çöp Sepeti'nden geri alınabilir. Her eşleşme grubunda en az bir fotoğraf korunur.")
            }
        }
        .sheet(isPresented: $showSettings) {
            SettingsPanel(
                visualTolerance: $model.visualTolerance,
                protectRAWInBulkSelection: $protectRAWInBulkSelection,
                interfaceLanguage: $interfaceLanguage
            )
        }
        .sheet(isPresented: $showHistory) {
            ScanHistoryPanel(
                records: model.history,
                localeIdentifier: appLocale.identifier,
                onOpen: { record in
                    showHistory = false
                    model.reopen(record)
                },
                onClear: { model.clearHistory() }
            )
        }
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                AppIconImage().frame(width: 42, height: 42)
                VStack(alignment: .leading, spacing: 2) {
                    Text("ARŞİV").font(.system(size: 10, weight: .black, design: .rounded)).tracking(2).foregroundStyle(.white.opacity(0.48))
                    Text("Canavarı").font(.system(size: 20, weight: .bold, design: .rounded)).foregroundStyle(.white)
                }
            }
            Button { model.chooseFolder(localeIdentifier: appLocale.identifier) } label: {
                Label("Klasörleri Tara", systemImage: "folder.badge.plus")
                    .font(.system(size: 13, weight: .semibold)).frame(maxWidth: .infinity, alignment: .leading)
            }.buttonStyle(.borderedProminent).tint(accent)
            VStack(alignment: .leading, spacing: 8) {
                sectionLabel("KÜTÜPHANE")
                filterRow("Tüm eşleşmeler", icon: "square.grid.2x2", kind: nil)
                filterRow("Birebir kopyalar", icon: "square.on.square", kind: .exact)
                filterRow("Benzer kareler", icon: "rectangle.stack", kind: .visuallySimilar)
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Image(systemName: "slider.horizontal.3").foregroundStyle(accent)
                        Text("BENZERLİK TOLERANSI").font(.system(size: 9, weight: .bold)).tracking(1).foregroundStyle(.white.opacity(0.38))
                        Spacer()
                        Text(AppLocalization.string(toleranceLabel, localeIdentifier: appLocale.identifier)).font(.system(size: 10, weight: .semibold)).foregroundStyle(accent)
                    }
                    Slider(value: Binding(
                        get: { Double(model.visualTolerance) },
                        set: { model.visualTolerance = Int($0) }
                    ), in: 2...6, step: 1).tint(accent)
                    Text("Eşik değişince Yeniden Tara'ya basın.").font(.system(size: 9)).foregroundStyle(.white.opacity(0.4))
                }.padding(.horizontal, 11).padding(.top, 3)
                Button { showHistory = true } label: {
                    Label("Tarama geçmişi", systemImage: "clock.arrow.circlepath")
                        .font(.system(size: 13, weight: .medium))
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.plain).foregroundStyle(.white.opacity(0.72))
                .padding(.horizontal, 11).padding(.vertical, 10)
            }
            selectionActions
            Button { showSettings = true } label: {
                Label("Ayarlar", systemImage: "gearshape")
                    .font(.system(size: 12, weight: .medium))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.bordered).tint(.white.opacity(0.4))
            Spacer()
            VStack(alignment: .leading, spacing: 8) {
                sectionLabel("TARAMA KAYNAĞI")
                Text(rootSummary)
                    .font(.system(size: 12, weight: .medium)).foregroundStyle(.white.opacity(0.68)).lineLimit(2)
                    .padding(11).frame(maxWidth: .infinity, alignment: .leading)
                    .background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 9))
            }
            HStack(spacing: 8) {
                Circle().fill(model.state == .scanning ? .orange : .green).frame(width: 7, height: 7)
                Text(localizedStatus(model.status)).font(.system(size: 11)).foregroundStyle(.white.opacity(0.55)).lineLimit(1)
            }
            if model.state == .scanning {
                ProgressView(value: model.progress).tint(accent)
            }
        }
        .padding(16).frame(width: 250).background(Color(red: 0.095, green: 0.10, blue: 0.135))
    }

    private var selectionActions: some View {
        VStack(alignment: .leading, spacing: 7) {
            sectionLabel("İŞLEMLER")
            Menu {
                Button("Birebir kopyaları seç", systemImage: "checkmark.circle") {
                    model.selectExactDuplicates(protectRAW: protectRAWInBulkSelection)
                }
                Button("Tüm gruplardaki kopyaları seç", systemImage: "checkmark.circle.fill") {
                    model.selectAllDuplicates(protectRAW: protectRAWInBulkSelection)
                }
                Menu("Uzantıya göre seç") {
                    ForEach(foundExtensions, id: \.self) { fileExtension in
                        Button(".\(fileExtension) dosyalarını seç") {
                            model.selectDuplicates(fileExtension: fileExtension)
                        }
                    }
                }
                Button("Seçimi temizle", systemImage: "xmark.circle") {
                    model.selectedURLs = []
                }
            } label: {
                Label("Birebir kopyaları seç", systemImage: "checklist")
                    .font(.system(size: 11, weight: .medium))
                    .lineLimit(1).minimumScaleFactor(0.8)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.bordered)
            .tint(.white.opacity(0.35))
            .disabled(model.groups.isEmpty || model.state == .scanning)

            Button { showTrashConfirmation = true } label: {
                Label("Çöp Sepeti · \(model.selectedURLs.count)", systemImage: "trash")
                    .font(.system(size: 11, weight: .medium))
                    .lineLimit(1).minimumScaleFactor(0.8)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.bordered)
            .tint(.red.opacity(0.75))
            .disabled(model.selectedURLs.isEmpty)

            Button { model.moveSelected(selectedKind: selectedKind, localeIdentifier: appLocale.identifier) } label: {
                Label("İncelemeye Taşı", systemImage: "tray.and.arrow.down")
                    .font(.system(size: 11, weight: .medium))
                    .lineLimit(1).minimumScaleFactor(0.8)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.borderedProminent)
            .tint(accent)
            .disabled(model.selectedURLs.isEmpty)
        }
    }

    private var topBar: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Arşivini hafiflet").font(.system(size: 25, weight: .bold, design: .rounded)).foregroundStyle(.white)
                Text("Aynı ve görsel olarak benzer kareleri gözden geçir.").font(.system(size: 13)).foregroundStyle(.white.opacity(0.52))
                if !model.roots.isEmpty {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("AKTİF KÜTÜPHANE")
                            .font(.system(size: 9, weight: .bold)).tracking(0.8)
                            .foregroundStyle(.white.opacity(0.38))
                        Text(model.roots.map(\.path).joined(separator: "\n"))
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundStyle(.white.opacity(0.52))
                            .fixedSize(horizontal: false, vertical: true)
                            .textSelection(.enabled)
                    }
                }
            }
            Spacer()
            if model.state == .scanning {
                Button { model.cancelScan() } label: { Label("Taramayı Durdur", systemImage: "stop.fill") }
                    .buttonStyle(.bordered).tint(.orange)
            } else if !model.roots.isEmpty {
                Button { model.scan() } label: { Label("Yeniden Tara", systemImage: "arrow.clockwise") }
                    .buttonStyle(.bordered).tint(.white.opacity(0.8))
            }
        }.padding(.horizontal, 28).padding(.vertical, 22)
    }

    private var emptyState: some View {
        VStack(spacing: 18) {
            ZStack {
                Circle().fill(accent.opacity(0.12)).frame(width: 92, height: 92)
                Image(systemName: model.state == .scanning ? "hourglass" : "sparkle.magnifyingglass")
                    .font(.system(size: 35, weight: .light)).foregroundStyle(accent)
            }
            Text(model.state == .scanning ? "Fotoğraflar inceleniyor" : "Arşivinde kopya avı başlat")
                .font(.system(size: 20, weight: .semibold, design: .rounded)).foregroundStyle(.white)
            Text(model.state == .scanning
                 ? localizedStatus(model.status)
                 : AppLocalization.string("Bir veya daha fazla klasör seç. Arşiv Canavarı kopyaları ve benzer kareleri bulsun.", localeIdentifier: appLocale.identifier))
                .font(.system(size: 13)).foregroundStyle(.white.opacity(0.55))
            if model.state == .scanning { ProgressView(value: model.progress).frame(width: 260).tint(accent) }
            if model.roots.isEmpty {
                Button { model.chooseFolder(localeIdentifier: appLocale.identifier) } label: { Label("Fotoğraf Klasörü Seç", systemImage: "folder") }
                    .buttonStyle(.borderedProminent).tint(accent).controlSize(.large)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity).background(panel.opacity(0.55), in: RoundedRectangle(cornerRadius: 18)).padding(.horizontal, 24).padding(.bottom, 14)
    }

    private var scanningState: some View {
        VStack(spacing: 15) {
            ScanAnimationView()
                .frame(width: 156, height: 156)
                .padding(.top, 6)

            VStack(spacing: 5) {
                Text("Arşiv taranıyor")
                    .font(.system(size: 21, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text(localizedStatus(model.status))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.white.opacity(0.56))
                    .lineLimit(1)
            }

            VStack(spacing: 7) {
                ProgressView(value: model.progress)
                    .tint(accent)
                HStack {
                    Text("%\(Int(model.progress * 100))")
                    Spacer()
                    Text("Taramayı istediğin zaman durdurabilirsin")
                }
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(.white.opacity(0.42))
            }
            .frame(maxWidth: 510)
            .padding(.horizontal, 12)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ScanFeatureCard(
                    icon: "doc.on.doc.fill",
                    title: "Birebir kopyalar",
                    detail: "Dosya içeriğini doğrulayarak aynı kopyaları bulur."
                )
                ScanFeatureCard(
                    icon: "square.stack.3d.up.fill",
                    title: "Benzer kareler",
                    detail: "Farklı biçimlerdeki ve yakın görselleri karşılaştırır."
                )
                ScanFeatureCard(
                    icon: "camera.raw",
                    title: "RAW ve PSD koruması",
                    detail: "Toplu seçimde bu dosyalar varsayılan olarak korunur."
                )
                ScanFeatureCard(
                    icon: "lock.fill",
                    title: "Yerel tarama",
                    detail: "Görseller Mac’inde incelenir, çevrimiçi yüklenmez."
                )
            }
            .frame(maxWidth: 580)
            .padding(.horizontal, 14)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(20)
        .background(panel.opacity(0.55), in: RoundedRectangle(cornerRadius: 18))
        .padding(.horizontal, 24)
        .padding(.bottom, 14)
    }

    private var resultsView: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("KOPYA GRUPLARI").font(.system(size: 10, weight: .bold)).tracking(1.5).foregroundStyle(.white.opacity(0.46))
                    Spacer(); Text("\(visibleGroups.count)").font(.system(size: 11, weight: .bold, design: .monospaced)).foregroundStyle(.white.opacity(0.6))
                }.padding(.horizontal, 16).padding(.vertical, 14)
                HStack(spacing: 7) {
                    Image(systemName: "arrow.up.arrow.down")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.45))
                    Text("Sıralama")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.white.opacity(0.55))
                    Picker("Sıralama", selection: $resultSortOrderRaw) {
                        ForEach(ResultSortOrder.allCases) { order in
                            Text(AppLocalization.string(order.title, localeIdentifier: appLocale.identifier)).tag(order.rawValue)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                    .controlSize(.small)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 12)
                .padding(.bottom, 8)
                ScrollView {
                    LazyVStack(spacing: 8) {
                        ForEach(sortedGroups(visibleGroups)) { group in groupRow(group) }
                    }.padding(.horizontal, 10).padding(.bottom, 12)
                }
            }
            .frame(width: 280).background(.black.opacity(0.12))
            Rectangle().fill(.white.opacity(0.08)).frame(width: 1)
            detailPane
        }
        .background(panel.opacity(0.72), in: RoundedRectangle(cornerRadius: 16)).padding(.horizontal, 24).padding(.bottom, 14)
    }

    private func groupRow(_ group: DuplicateGroup) -> some View {
        let active = model.selectedGroupID == group.id
        return Button { model.selectedGroupID = group.id; model.selectedURLs = [] } label: {
            HStack(spacing: 11) {
                LocalPhotoPreview(url: group.photos[0].url)
                    .frame(width: 38, height: 38).clipShape(RoundedRectangle(cornerRadius: 9))
                    .contextMenu { previewActions(for: group.photos[0]) }
                VStack(alignment: .leading, spacing: 4) {
                    Text(AppLocalization.formatted(
                        group.kind == .exact ? "%lld birebir kopya" : "%lld benzer kare",
                        localeIdentifier: appLocale.identifier,
                        arguments: [group.photos.count as CVarArg]
                    ))
                        .font(.system(size: 12, weight: .semibold)).foregroundStyle(.white)
                    let sizeText = ByteCountFormatter.string(
                        fromByteCount: group.kind == .exact ? group.wastedBytes : group.totalBytes,
                        countStyle: .file
                    )
                    Text(AppLocalization.formatted(
                        group.kind == .exact ? "%@ kazanım" : "%@ toplam",
                        localeIdentifier: appLocale.identifier,
                        arguments: [sizeText as CVarArg]
                    ))
                        .font(.system(size: 10)).foregroundStyle(.white.opacity(0.48)).lineLimit(1)
                }
                Spacer(minLength: 0)
            }.padding(10).background(active ? .white.opacity(0.09) : .clear, in: RoundedRectangle(cornerRadius: 11))
                .overlay(RoundedRectangle(cornerRadius: 11).stroke(active ? accent.opacity(0.5) : .clear, lineWidth: 1))
        }.buttonStyle(.plain)
    }

    private var detailPane: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Karşılaştır ve seç").font(.system(size: 16, weight: .semibold, design: .rounded)).foregroundStyle(.white)
                    Text("Tutmak istemediğin kopyaları işaretle.").font(.system(size: 11)).foregroundStyle(.white.opacity(0.48))
                }
                Spacer()
                Text(AppLocalization.string(selectedVisibleGroup.map { $0.kind == .exact ? "BİREBİR EŞLEŞME" : "GÖRSEL BENZERLİK · KONTROL ET" } ?? "EŞLEŞME YOK", localeIdentifier: appLocale.identifier))
                    .font(.system(size: 9, weight: .bold)).tracking(0.7)
                    .foregroundStyle(selectedVisibleGroup == nil ? Color.white.opacity(0.5) : (selectedVisibleGroup?.kind == .exact ? Color.green : accent))
                    .padding(.horizontal, 9).padding(.vertical, 6)
                    .background((selectedVisibleGroup == nil ? Color.white : (selectedVisibleGroup?.kind == .exact ? Color.green : accent)).opacity(0.1), in: Capsule())
            }
            if let group = selectedVisibleGroup {
                ScrollView {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 190), spacing: 12)], spacing: 12) {
                        ForEach(sortedPhotos(in: group)) { photo in photoCard(photo, group: group) }
                    }
                }
                HStack(spacing: 8) {
                    Image(systemName: "info.circle").foregroundStyle(accent)
                    Text(AppLocalization.string(group.kind == .exact
                         ? "Dosyalar SHA‑256 ile birebir doğrulandı. Her grupta bir dosya korunur; diğer kopyaları inceleme klasörüne taşıyabilirsiniz."
                         : "Küçük önizlemelerin görsel parmak izi benziyor. Kartlardaki görselleri ve dosya yollarını karşılaştırıp karar verin.",
                         localeIdentifier: appLocale.identifier))
                        .font(.system(size: 11)).foregroundStyle(.white.opacity(0.57))
                }
                .padding(11).frame(maxWidth: .infinity, alignment: .leading).background(.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 9))
            } else {
                VStack(spacing: 10) {
                    Image(systemName: "checkmark.circle").font(.system(size: 30, weight: .light)).foregroundStyle(.green.opacity(0.75))
                    Text("Bu görünümde eşleşme yok").font(.system(size: 13, weight: .medium)).foregroundStyle(.white.opacity(0.68))
                }.frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }.padding(18).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func photoCard(_ photo: ScannedPhoto, group: DuplicateGroup) -> some View {
        let marked = model.selectedURLs.contains(photo.url)
        let keep = model.willKeep(photo.url, in: group)
        return VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .topTrailing) {
                LocalPhotoPreview(url: photo.url)
                if keep {
                    Text("KORUNACAK KARE").font(.system(size: 8, weight: .bold)).tracking(0.7).foregroundStyle(.white)
                        .padding(.horizontal, 8).padding(.vertical, 5).background(.green.opacity(0.8), in: Capsule()).padding(8)
                }
            }
            .frame(height: 155)
            .clipped()
            .contextMenu { previewActions(for: photo) }
            VStack(alignment: .leading, spacing: 6) {
                Text(photo.name).font(.system(size: 11, weight: .semibold)).foregroundStyle(.white).lineLimit(1)
                Text(photo.url.deletingLastPathComponent().path).font(.system(size: 9, design: .monospaced)).foregroundStyle(.white.opacity(0.44)).lineLimit(1).help(photo.url.path)
                HStack {
                    Text(photo.formatName.isEmpty ? AppLocalization.string("GÖRÜNTÜ", localeIdentifier: appLocale.identifier) : photo.formatName)
                    Spacer()
                    if let dimensions = photo.dimensions { Text(dimensions) }
                }.font(.system(size: 9, weight: .medium, design: .monospaced)).foregroundStyle(accent.opacity(0.9))
                HStack { Text(photo.formattedSize); Spacer(); if let modified = photo.modified { Text(modified, style: .date) } }
                    .font(.system(size: 9)).foregroundStyle(.white.opacity(0.46))
                Button { model.toggle(photo.url, in: group) } label: {
                    Label(LocalizedStringKey(keep ? "Korunacak kare" : (marked ? "Taşınacak" : (group.kind == .exact ? "Kopyayı seç" : "Kareyi seç"))),
                          systemImage: keep ? "lock.fill" : (marked ? "checkmark.circle.fill" : "circle"))
                        .font(.system(size: 10, weight: .semibold)).frame(maxWidth: .infinity)
                }.buttonStyle(.bordered).tint(marked ? accent : .white.opacity(0.25)).disabled(keep).padding(.top, 2)
            }.padding(10)
        }.background(.white.opacity(marked ? 0.075 : 0.035), in: RoundedRectangle(cornerRadius: 11))
            .overlay(RoundedRectangle(cornerRadius: 11).stroke(marked ? accent.opacity(0.7) : .white.opacity(0.08), lineWidth: 1))
    }

    @ViewBuilder
    private func previewActions(for photo: ScannedPhoto) -> some View {
        Button("Klasörde Göster", systemImage: "folder") {
            NSWorkspace.shared.activateFileViewerSelecting([photo.url])
        }
        Button("Görüntüle", systemImage: "eye") {
            NSWorkspace.shared.open(photo.url)
        }
    }

    private var bottomBar: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text(model.state == .scanning
                     ? "Tarama sürüyor · %\(Int(model.progress * 100))"
                     : (model.selectedURLs.isEmpty
                        ? localizedStatus(model.status)
                        : "\(model.selectedURLs.count) seçili · \(ByteCountFormatter.string(fromByteCount: model.selectedBytes, countStyle: .file) )"))
                    .font(.system(size: 11, weight: .semibold)).foregroundStyle(.white.opacity(0.8))
                Text("Taşıma kalıcı silme yapmaz; seçtiğiniz inceleme klasörüne aktarır.").font(.system(size: 10)).foregroundStyle(.white.opacity(0.4))
            }
        }.padding(.horizontal, 24).padding(.vertical, 14).background(.black.opacity(0.13))
    }

    private func sectionLabel(_ title: String) -> some View {
        Text(AppLocalization.string(title, localeIdentifier: appLocale.identifier)).font(.system(size: 9, weight: .bold)).tracking(1.5).foregroundStyle(.white.opacity(0.38)).padding(.horizontal, 11)
    }

    private func filterRow(_ title: String, icon: String, kind: DuplicateGroup.Kind?) -> some View {
        let active = selectedKind == kind
        let count = kind.map { value in model.groups.filter { $0.kind == value }.count } ?? model.groups.count
        return Button {
            selectedKind = kind
            model.selectedGroupID = model.groups.first { kind == nil || $0.kind == kind }?.id
            model.selectedURLs = []
        } label: {
            HStack(spacing: 9) {
                Image(systemName: icon).frame(width: 16)
                Text(AppLocalization.string(title, localeIdentifier: appLocale.identifier))
                Spacer(minLength: 4)
                Text("\(count)").font(.system(size: 10, weight: .semibold, design: .monospaced)).foregroundStyle(.white.opacity(0.45))
            }
            .font(.system(size: 12, weight: .medium)).foregroundStyle(.white.opacity(active ? 0.9 : 0.48))
            .padding(.horizontal, 11).padding(.vertical, 10).frame(maxWidth: .infinity, alignment: .leading)
            .background(active ? .white.opacity(0.08) : .clear, in: RoundedRectangle(cornerRadius: 9))
        }.buttonStyle(.plain)
    }
}

private struct ScanHistoryPanel: View {
    @Environment(\.dismiss) private var dismiss
    let records: [ScanHistoryRecord]
    let localeIdentifier: String
    let onOpen: (ScanHistoryRecord) -> Void
    let onClear: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(AppLocalization.string("Tarama geçmişi", localeIdentifier: localeIdentifier))
                        .font(.system(size: 21, weight: .bold, design: .rounded))
                    Text(AppLocalization.string("Son 30 tamamlanan tarama bu Mac’te saklanır.", localeIdentifier: localeIdentifier))
                        .font(.system(size: 11)).foregroundStyle(.secondary)
                }
                Spacer()
                if !records.isEmpty {
                    Button(AppLocalization.string("Geçmişi Temizle", localeIdentifier: localeIdentifier), role: .destructive, action: onClear)
                }
                Button(AppLocalization.string("Bitti", localeIdentifier: localeIdentifier)) { dismiss() }
                    .keyboardShortcut(.defaultAction)
            }

            if records.isEmpty {
                ContentUnavailableView(
                    AppLocalization.string("Henüz tarama yok", localeIdentifier: localeIdentifier),
                    systemImage: "clock.arrow.circlepath",
                    description: Text(AppLocalization.string("Tamamlanan taramalar burada görünür.", localeIdentifier: localeIdentifier))
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 8) {
                        ForEach(records) { record in
                            Button { onOpen(record) } label: {
                                VStack(alignment: .leading, spacing: 7) {
                                    HStack {
                                        Text(record.completedAt, format: .dateTime.year().month(.abbreviated).day().hour().minute())
                                            .font(.system(size: 12, weight: .semibold))
                                        Spacer()
                                        Text(AppLocalization.formatted(
                                            "%lld birebir · %lld benzer",
                                            localeIdentifier: localeIdentifier,
                                            arguments: [record.exactGroupCount as CVarArg, record.visuallySimilarGroupCount as CVarArg]
                                        ))
                                        .font(.system(size: 10, weight: .medium)).foregroundStyle(.secondary)
                                    }
                                    Text(record.rootPaths.joined(separator: "\n"))
                                        .font(.system(size: 10, design: .monospaced)).foregroundStyle(.secondary)
                                        .lineLimit(3).textSelection(.enabled)
                                    Text(AppLocalization.string("Kaynakları yeniden tara", localeIdentifier: localeIdentifier))
                                        .font(.system(size: 10, weight: .semibold)).foregroundStyle(Color(red: 0.94, green: 0.55, blue: 0.34))
                                }
                                .padding(12).frame(maxWidth: .infinity, alignment: .leading)
                                .background(.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 10))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
        .padding(22).frame(width: 620, height: 460)
        .background(Color(red: 0.08, green: 0.09, blue: 0.12))
        .preferredColorScheme(.dark)
    }
}

private struct SettingsPanel: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @Binding var visualTolerance: Int
    @Binding var protectRAWInBulkSelection: Bool
    @Binding var interfaceLanguage: String

    private var toleranceLabel: String {
        switch visualTolerance {
        case ...4: "Sıkı"
        case 5...6: "Dengeli"
        default: "Geniş"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            HStack(spacing: 12) {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(Color(red: 0.94, green: 0.47, blue: 0.25))
                VStack(alignment: .leading, spacing: 3) {
                    Text("Ayarlar").font(.system(size: 22, weight: .bold, design: .rounded))
                    Text("Tarama ve seçim tercihleri").font(.system(size: 12)).foregroundStyle(.secondary)
                }
                Spacer()
                Button("Bitti") { dismiss() }.keyboardShortcut(.defaultAction)
            }

            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Label("Benzerlik toleransı", systemImage: "slider.horizontal.3")
                        .font(.system(size: 14, weight: .semibold))
                    Spacer()
                    Text("\(AppLocalization.string(toleranceLabel, localeIdentifier: locale.identifier)) · \(visualTolerance)")
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundStyle(Color(red: 0.94, green: 0.55, blue: 0.34))
                }
                Slider(value: Binding(
                    get: { Double(visualTolerance) },
                    set: { visualTolerance = Int($0) }
                ), in: 2...6, step: 1)
                Text("Düşük eşik daha yakın kareleri bulur. Yüksek eşik daha çok aday getirir. Değişiklik yeni taramada uygulanır.")
                    .font(.system(size: 11)).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(16)
            .background(.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 9) {
                Label("Arayüz dili", systemImage: "globe")
                    .font(.system(size: 14, weight: .semibold))
                Picker("Arayüz dili", selection: $interfaceLanguage) {
                    Text("Sistem dili").tag("system")
                    Text("Türkçe").tag("tr")
                    Text("English").tag("en")
                }
                .labelsHidden()
                .pickerStyle(.menu)
                Text("Uygulama sistem dilini izler. Türkçe ve İngilizce dışındaki dillerde Türkçe görünür.")
                    .font(.system(size: 11)).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(16)
            .background(.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 9) {
                Toggle(isOn: $protectRAWInBulkSelection) {
                    Label("RAW ve PSD dosyalarını toplu seçimde koru", systemImage: "camera.raw")
                        .font(.system(size: 14, weight: .semibold))
                }
                Text("Açıkken ‘Tüm gruplardaki kopyaları seç’ RAW ve PSD dosyalarını işaretlemez. Bu dosya türlerini seçip Çöp Sepeti'ne göndermek istersen ayrıca uyarılırsın.")
                    .font(.system(size: 11)).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.leading, 27)
            }
            .padding(16)
            .background(.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 12))
        }
        .padding(26)
        .frame(width: 500)
        .background(Color(red: 0.08, green: 0.09, blue: 0.12))
        .preferredColorScheme(.dark)
    }
}

private struct ScanAnimationView: View {
    @State private var isAnimating = false

    private let accent = Color(red: 0.94, green: 0.47, blue: 0.25)

    var body: some View {
        ZStack {
            Circle()
                .fill(accent.opacity(0.08))
                .frame(width: 142, height: 142)
                .scaleEffect(isAnimating ? 1.04 : 0.92)
                .animation(.easeInOut(duration: 1.7).repeatForever(autoreverses: true), value: isAnimating)

            Circle()
                .stroke(.white.opacity(0.09), style: StrokeStyle(lineWidth: 1, dash: [3, 6]))
                .frame(width: 128, height: 128)

            Circle()
                .trim(from: 0.05, to: 0.34)
                .stroke(
                    AngularGradient(colors: [accent.opacity(0.12), accent, .orange.opacity(0.72)], center: .center),
                    style: StrokeStyle(lineWidth: 4, lineCap: .round)
                )
                .frame(width: 128, height: 128)
                .rotationEffect(.degrees(isAnimating ? 360 : 0))
                .animation(.linear(duration: 2.4).repeatForever(autoreverses: false), value: isAnimating)

            RoundedRectangle(cornerRadius: 23)
                .fill(LinearGradient(colors: [accent, Color(red: 0.71, green: 0.25, blue: 0.19)], startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: 72, height: 72)
                .shadow(color: accent.opacity(0.34), radius: 18, y: 5)
                .overlay {
                    Image(systemName: "viewfinder")
                        .font(.system(size: 35, weight: .light))
                        .foregroundStyle(.white)
                }

            AppIconImage()
                .frame(width: 34, height: 34)
                .clipShape(Circle())
                .overlay(Circle().stroke(.white.opacity(0.12), lineWidth: 1))
                .offset(x: 48, y: 43)
                .offset(y: isAnimating ? -3 : 3)
                .animation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true), value: isAnimating)
        }
        .onAppear { isAnimating = true }
    }
}

private struct ScanFeatureCard: View {
    @Environment(\.locale) private var locale
    let icon: String
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Color(red: 0.94, green: 0.55, blue: 0.34))
                .frame(width: 20, height: 20)
            VStack(alignment: .leading, spacing: 3) {
                Text(AppLocalization.string(title, localeIdentifier: locale.identifier))
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.84))
                Text(AppLocalization.string(detail, localeIdentifier: locale.identifier))
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.48))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(11)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 10))
    }
}

private struct LocalPhotoPreview: View {
    let url: URL
    @State private var preview: NSImage?

    var body: some View {
        Group {
            if let preview {
                Image(nsImage: preview)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(maxWidth: .infinity, maxHeight: 155)
                    .background(.black.opacity(0.25))
            } else {
                Rectangle().fill(.black.opacity(0.25)).overlay {
                    Image(systemName: "photo").foregroundStyle(.white.opacity(0.25))
                }
            }
        }
        .onAppear {
            guard preview == nil,
                  let source = CGImageSourceCreateWithURL(url as CFURL, nil),
                  let thumbnail = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                    kCGImageSourceCreateThumbnailFromImageIfAbsent: true,
                    kCGImageSourceCreateThumbnailWithTransform: true,
                    kCGImageSourceThumbnailMaxPixelSize: 720
                  ] as CFDictionary) else { return }
            preview = NSImage(cgImage: thumbnail, size: .zero)
        }
    }
}
