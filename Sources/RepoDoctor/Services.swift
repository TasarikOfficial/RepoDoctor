import Foundation
import AppKit
import UniformTypeIdentifiers

struct SystemDiagnostics {
    func run() async -> [ToolDiagnostic] { await withTaskGroup(of: ToolDiagnostic?.self) { group in for item in tools { group.addTask { await self.check(item) } }; var result: [ToolDiagnostic] = []; for await item in group { if let item { result.append(item) } }; return result.sorted { $0.name < $1.name } } }
    private let tools = [("macOS", "sw_vers", ["-productVersion"]), ("Mimari", "uname", ["-m"]), ("Xcode Command Line Tools", "xcode-select", ["-p"]), ("Homebrew", "brew", ["--version"]), ("Git", "git", ["--version"]), ("Node.js", "node", ["--version"]), ("npm", "npm", ["--version"]), ("pnpm", "pnpm", ["--version"]), ("Yarn", "yarn", ["--version"]), ("Python", "python3", ["--version"]), ("pip", "pip3", ["--version"]), ("uv", "uv", ["--version"]), ("Rust", "rustc", ["--version"]), ("Cargo", "cargo", ["--version"]), ("Go", "go", ["version"]), ("Java", "java", ["-version"]), ("Docker", "docker", ["--version"]), ("Swift", "swift", ["--version"]), ("CMake", "cmake", ["--version"]), (".NET", "dotnet", ["--version"]), ("Ollama", "ollama", ["--version"]), ("Rosetta", "sysctl", ["-in", "sysctl.proc_translated"])]
    private func check(_ item: (String, String, [String])) async -> ToolDiagnostic? { let result = await Task.detached { () -> (String?, String?, Bool, String) in guard let path = ProcessRunner.resolve(item.1) else { return (nil, nil, false, "Kurulu değil veya PATH üzerinde bulunamadı") }; guard let output = ProcessRunner.run(executable: path, arguments: item.2) else { return ("Executable bulundu; sorgu zaman aşımına uğradı", path, true, "Executable bulundu ancak sürüm sorgusu tamamlanamadı") }; let text = output.output.trimmingCharacters(in: .whitespacesAndNewlines); if output.status == 0 { return (text, path, true, "Salt okunur kontrol başarılı") }; if item.0 == "Xcode Command Line Tools" { return (text.isEmpty ? "Xcode Command Line Tools yolu bulunamadı" : text, path, false, "Xcode Command Line Tools kurulu görünmüyor") }; return (text.isEmpty ? "Executable bulundu; sürüm sorgusu başarısız" : text, path, true, "Executable bulundu; sürüm sorgusu başarısız") }.value; return ToolDiagnostic(name: item.0, command: ([item.1] + item.2).joined(separator: " "), version: result.0, path: result.1, installed: result.2, detail: result.3) }
}

private enum ProcessRunner {
    struct Result { let output: String; let status: Int32 }
    static func resolve(_ command: String) -> String? {
        let directories = ["/opt/homebrew/bin", "/usr/local/bin", "/usr/bin", "/bin", "/usr/sbin", "/sbin"]
        return directories.lazy.map { "\($0)/\(command)" }.first { FileManager.default.isExecutableFile(atPath: $0) }
    }
    static func run(executable: String, arguments: [String], timeout: TimeInterval = 3) -> Result? {
        let process = Process(); let pipe = Pipe(); process.executableURL = URL(fileURLWithPath: executable); process.arguments = arguments; process.standardOutput = pipe; process.standardError = pipe
        var environment = ProcessInfo.processInfo.environment
        environment["PATH"] = "/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
        process.environment = environment
        do { try process.run() } catch { return nil }
        let finished = DispatchSemaphore(value: 0)
        DispatchQueue.global(qos: .utility).async { process.waitUntilExit(); finished.signal() }
        if finished.wait(timeout: .now() + timeout) == .timedOut { process.terminate(); _ = finished.wait(timeout: .now() + 1); return nil }
        let data = pipe.fileHandleForReading.readDataToEndOfFile(); return Result(output: String(data: data, encoding: .utf8) ?? "", status: process.terminationStatus)
    }
}

struct DiskService {
    func mountedDisks() -> [DiskInfo] {
        (FileManager.default.mountedVolumeURLs(includingResourceValuesForKeys: [.volumeNameKey, .volumeTotalCapacityKey, .volumeAvailableCapacityKey, .volumeIsLocalKey, .volumeIsReadOnlyKey], options: [.skipHiddenVolumes]) ?? []).compactMap { url in
            guard let values = try? url.resourceValues(forKeys: [.volumeNameKey, .volumeTotalCapacityKey, .volumeAvailableCapacityKey, .volumeIsLocalKey, .volumeIsReadOnlyKey]) else { return nil }
            return DiskInfo(id: url, name: values.volumeName ?? url.lastPathComponent, mountPoint: url, freeSpace: values.volumeAvailableCapacity.map(Int64.init), totalSpace: values.volumeTotalCapacity.map(Int64.init), fileSystem: values.volumeIsLocal == true ? "Yerel APFS/HFS+" : "Harici veya ağ diski", writable: values.volumeIsReadOnly != true)
        }.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }
}

struct ReportExporter {
    static func markdown(_ analysis: Analysis) -> String { var text = "# RepoDoctor Raporu\n\n## \(analysis.repository.fullName)\n\n\(analysis.repository.description ?? "Açıklama belirtilmemiş.")\n\n- Yıldız: \(analysis.repository.stars)\n- Lisans: \(analysis.repository.licenseName ?? "Belirtilmemiş")\n- Analiz: \(analysis.analyzedAt.formatted())\n\n## Teknolojiler\n\n"; text += analysis.languages.sorted { $0.value > $1.value }.map { "- \($0.key): \($0.value) byte" }.joined(separator: "\n"); text += "\n\n## Gereksinimler\n\n" + analysis.requirements.map { "- \($0)" }.joined(separator: "\n"); text += "\n\n## Platform\n\n" + analysis.platforms.map { "- \($0.key): \($0.value)" }.sorted().joined(separator: "\n"); text += "\n\n## Kurulum\n\n" + analysis.steps.enumerated().map { "### Adım \($0.offset + 1): \($0.element.title)\n\n\($0.element.explanation)\n\n```sh\n\($0.element.command ?? "Komut belirtilmemiş")\n```" }.joined(separator: "\n\n"); text += "\n\n## Güvenlik bulguları\n\n" + (analysis.findings.isEmpty ? "Statik incelemede işaretlenen bir bulgu yok." : analysis.findings.map { "- [\($0.severity.rawValue)] \($0.file): \($0.title) — \($0.detail)" }.joined(separator: "\n")); return text }
    static func saveMarkdown(_ analysis: Analysis) { let panel = NSSavePanel(); panel.nameFieldStringValue = "RepoDoctor-\(analysis.repository.name).md"; panel.allowedContentTypes = [.plainText]; if panel.runModal() == .OK, let url = panel.url { try? markdown(analysis).write(to: url, atomically: true, encoding: .utf8) } }
    static func savePDF(_ analysis: Analysis) { let panel = NSSavePanel(); panel.nameFieldStringValue = "RepoDoctor-\(analysis.repository.name).pdf"; panel.allowedContentTypes = [.pdf]; guard panel.runModal() == .OK, let url = panel.url else { return }; let view = NSTextView(frame: NSRect(x: 0, y: 0, width: 612, height: 792)); view.string = markdown(analysis); let data = view.dataWithPDF(inside: view.bounds); try? data.write(to: url, options: .atomic) }
}
