import Foundation
import SwiftUI

enum RepoDoctorMetadata {
    static let version = "1.2.2"
    static let productName = "RepoDoctor"
}

struct Repository: Codable, Identifiable, Hashable {
    let id: Int
    let fullName: String
    let htmlURL: URL
    let description: String?
    let stars: Int
    let openIssues: Int
    let defaultBranch: String
    let updatedAt: Date?
    let licenseName: String?
    let owner: String
    let name: String
}

struct RepoFile: Codable, Hashable { let path: String; let type: String; let size: Int?; let downloadURL: URL? }
struct ReleaseAsset: Codable, Hashable { let name: String; let browserDownloadURL: URL; let size: Int }
extension ReleaseAsset {
    var isInstallable: Bool {
        [".dmg", ".pkg", ".zip", ".exe", ".msi", ".appimage", ".deb", ".rpm", ".tar.gz", ".tgz"]
            .contains { name.lowercased().hasSuffix($0) }
    }
}
struct Release: Codable, Identifiable, Hashable { let id: Int; let tagName: String; let name: String?; let htmlURL: URL; let assets: [ReleaseAsset]; let prerelease: Bool }
struct ToolDiagnostic: Identifiable, Hashable { let id = UUID(); let name: String; let command: String; let version: String?; let path: String?; let installed: Bool; let detail: String }
struct DiskInfo: Identifiable, Hashable { let id: URL; let name: String; let mountPoint: URL; let freeSpace: Int64?; let totalSpace: Int64?; let fileSystem: String; let writable: Bool; var freeDescription: String { guard let freeSpace else { return "Bilinmiyor" }; return ByteCountFormatter.string(fromByteCount: freeSpace, countStyle: .file) } }
struct SecurityFinding: Codable, Identifiable, Hashable { let id: UUID; let severity: Severity; let file: String; let line: Int?; let title: String; let detail: String; init(id: UUID = UUID(), severity: Severity, file: String, line: Int?, title: String, detail: String) { self.id = id; self.severity = severity; self.file = file; self.line = line; self.title = title; self.detail = detail } }
enum Severity: String, Codable, CaseIterable, Hashable { case high = "Yüksek", medium = "Orta", low = "Düşük", info = "Bilgi" }
struct InstallStep: Codable, Identifiable, Hashable { let id: UUID; let title: String; let explanation: String; let command: String?; let expected: String; let warning: String?; init(id: UUID = UUID(), title: String, explanation: String, command: String?, expected: String, warning: String?) { self.id = id; self.title = title; self.explanation = explanation; self.command = command; self.expected = expected; self.warning = warning } }
struct Analysis: Codable, Identifiable, Hashable {
    let id: UUID; let repository: Repository; let readme: String?; let manifests: [String: String]; let files: [RepoFile]; let languages: [String: Int]; let releases: [Release]; let analyzedAt: Date; let requirements: [String]; let platforms: [String: String]; let findings: [SecurityFinding]; let steps: [InstallStep]
}

enum AppAppearance: String, CaseIterable { case system, light, dark
    var colorScheme: ColorScheme? { self == .system ? nil : (self == .dark ? .dark : .light) }
}
enum AppLanguage: String, CaseIterable { case turkish = "tr", english = "en"; var title: String { self == .turkish ? "Türkçe" : "English" } }

@MainActor final class AppModel: ObservableObject {
    @Published var section: AppSection = .overview
    @Published var urlText = ""
    @Published var isAnalyzing = false
    @Published var progress = 0.0
    @Published var progressMessage = ""
    @Published var errorMessage: String?
    @Published var current: Analysis?
    @Published var history: [Analysis] = []
    @Published var diagnostics: [ToolDiagnostic] = []
    @AppStorage("appearance") var appearanceRaw = AppAppearance.system.rawValue
    @AppStorage("language") var languageRaw = AppLanguage.turkish.rawValue
    @AppStorage("installationPath") var installationPath = ""
    var appearance: AppAppearance { get { AppAppearance(rawValue: appearanceRaw) ?? .system } set { appearanceRaw = newValue.rawValue; objectWillChange.send() } }
    var language: AppLanguage { get { AppLanguage(rawValue: languageRaw) ?? .turkish } set { languageRaw = newValue.rawValue; objectWillChange.send() } }
    private let store = HistoryStore()
    private var analysisTask: Task<Void, Never>?
    init() { history = store.load() }

    func analyze() {
        guard !isAnalyzing else { return }
        isAnalyzing = true; errorMessage = nil; progress = 0; section = .overview
        let input = urlText
        analysisTask = Task { [weak self] in
            guard let self else { return }
            do {
                let result = try await AnalysisEngine().analyze(input) { [weak self] value, message in
                    Task { @MainActor in self?.progress = value; self?.progressMessage = message }
                }
                current = result; history.removeAll { $0.repository.id == result.repository.id }; history.insert(result, at: 0); store.save(history); progress = 1; progressMessage = "Analiz tamamlandı"
            } catch { errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription }
            isAnalyzing = false
            self.analysisTask = nil
        }
    }
    func cancelAnalysis() { analysisTask?.cancel(); analysisTask = nil; isAnalyzing = false; progressMessage = "Analiz iptal edildi" }
    func resetAnalysis() { urlText = ""; current = nil; errorMessage = nil; section = .newAnalysis }
    func select(_ analysis: Analysis) { current = analysis; urlText = analysis.repository.htmlURL.absoluteString; section = .overview }
    func runDiagnostics() { Task { diagnostics = await SystemDiagnostics().run() } }
    func deleteHistory() { history = []; store.save([]) }
}

final class HistoryStore {
    private var url: URL { FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("RepoDoctor/history.json") }
    func load() -> [Analysis] { (try? Data(contentsOf: url)).flatMap { try? JSONDecoder.repoDoctor.decode([Analysis].self, from: $0) } ?? [] }
    func save(_ items: [Analysis]) { try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true); try? JSONEncoder.repoDoctor.encode(items).write(to: url, options: .atomic) }
}
extension JSONDecoder { static var repoDoctor: JSONDecoder { let d = JSONDecoder(); d.dateDecodingStrategy = .iso8601; return d } }
extension JSONEncoder { static var repoDoctor: JSONEncoder { let e = JSONEncoder(); e.dateEncodingStrategy = .iso8601; e.outputFormatting = .prettyPrinted; return e } }
