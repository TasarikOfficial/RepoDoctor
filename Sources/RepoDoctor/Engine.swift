import Foundation

enum RepoDoctorError: LocalizedError { case invalidURL, notFound, rateLimited, network(String)
    var errorDescription: String? { switch self { case .invalidURL: "Geçerli bir public GitHub deposu bağlantısı girin."; case .notFound: "Depo bulunamadı veya erişilemiyor."; case .rateLimited: "GitHub API istek limiti doldu. Bir süre sonra tekrar deneyin."; case .network(let text): "GitHub bağlantısı kurulamadı: \(text)" } }
}

struct GitHubAPI {
    let session: URLSession = { let c = URLSessionConfiguration.ephemeral; c.timeoutIntervalForRequest = 20; c.requestCachePolicy = .returnCacheDataElseLoad; return URLSession(configuration: c) }()
    func get<T: Decodable>(_ path: String, as type: T.Type) async throws -> T {
        var request = URLRequest(url: URL(string: "https://api.github.com\(path)")!); request.setValue("RepoDoctor/\(RepoDoctorMetadata.version)", forHTTPHeaderField: "User-Agent"); request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        do { let (data, response) = try await session.data(for: request); guard let http = response as? HTTPURLResponse else { throw RepoDoctorError.network("Geçersiz yanıt") }; if http.statusCode == 403 { throw RepoDoctorError.rateLimited }; guard http.statusCode == 200 else { throw RepoDoctorError.notFound }; return try JSONDecoder.repoDoctor.decode(T.self, from: data) } catch let error as RepoDoctorError { throw error } catch { throw RepoDoctorError.network(error.localizedDescription) }
    }
}

private struct GitHubRepo: Decodable { let id: Int; let fullName: String; let htmlURL: URL; let description: String?; let stargazersCount: Int; let openIssuesCount: Int; let defaultBranch: String; let updatedAt: Date?; let license: License?; let owner: Owner; let name: String
    struct License: Decodable { let name: String? }; struct Owner: Decodable { let login: String }
    enum CodingKeys: String, CodingKey { case id, fullName = "full_name", htmlURL = "html_url", description, stargazersCount = "stargazers_count", openIssuesCount = "open_issues_count", defaultBranch = "default_branch", updatedAt = "updated_at", license, owner, name }
}
private struct LanguageMap: Decodable { let values: [String: Int] }
private struct ContentItem: Decodable { let name: String; let path: String; let type: String; let size: Int?; let downloadURL: URL?; enum CodingKeys: String, CodingKey { case name, path, type, size, downloadURL = "download_url" } }

struct AnalysisEngine {
    func analyze(_ input: String, progress: @escaping (Double, String) -> Void) async throws -> Analysis {
        guard let parts = parse(input) else { throw RepoDoctorError.invalidURL }; let api = GitHubAPI(); progress(0.08, "GitHub deposuna bağlanılıyor")
        let raw: GitHubRepo = try await api.get("/repos/\(parts.owner)/\(parts.name)", as: GitHubRepo.self)
        try Task.checkCancellation()
        let repo = Repository(id: raw.id, fullName: raw.fullName, htmlURL: raw.htmlURL, description: raw.description, stars: raw.stargazersCount, openIssues: raw.openIssuesCount, defaultBranch: raw.defaultBranch, updatedAt: raw.updatedAt, licenseName: raw.license?.name, owner: raw.owner.login, name: raw.name)
        progress(0.25, "Proje dosyaları okunuyor")
        let contents = (try? await api.get("/repos/\(parts.owner)/\(parts.name)/git/trees/\(raw.defaultBranch)?recursive=1", as: TreeResponse.self).tree) ?? []
        try Task.checkCancellation()
        let files = contents.map { RepoFile(path: $0.path, type: $0.type == "blob" ? "file" : "folder", size: $0.size, downloadURL: nil) }
        progress(0.42, "README ve manifestler inceleniyor")
        let readme = try? await api.get("/repos/\(parts.owner)/\(parts.name)/readme", as: ReadmeResponse.self).decodedContent
        let manifestPaths = ["package.json", "package-lock.json", "pnpm-lock.yaml", "yarn.lock", "requirements.txt", "pyproject.toml", "Cargo.toml", "go.mod", "Gemfile", "Dockerfile", "compose.yaml", "docker-compose.yml", "Makefile", "CMakeLists.txt", ".nvmrc", ".node-version", ".gitmodules", ".env.example", "install.sh", "setup.sh"]
        var manifests: [String: String] = [:]
        for path in manifestPaths where contents.contains(where: { $0.path.caseInsensitiveCompare(path) == .orderedSame }) {
            if let response = try? await api.get("/repos/\(parts.owner)/\(parts.name)/contents/\(path)", as: ReadmeResponse.self), let text = response.decodedContent { manifests[path] = text }
        }
        let languages = (try? await api.get("/repos/\(parts.owner)/\(parts.name)/languages", as: [String: Int].self)) ?? [:]
        progress(0.58, "Dağıtım seçenekleri bulunuyor")
        let releases = (try? await api.get("/repos/\(parts.owner)/\(parts.name)/releases?per_page=10", as: [ReleaseResponse].self))?.map { $0.model } ?? []
        try Task.checkCancellation()
        progress(0.72, "Kurulum ve platform uyumluluğu belirleniyor")
        let text = (readme ?? "") + "\n" + manifests.values.joined(separator: "\n") + "\n" + files.map(\.path).joined(separator: "\n")
        let requirements = Detector.requirements(files: files, text: text); let platforms = Detector.platforms(files: files, text: text, releases: releases); let steps = Detector.installSteps(files: files, repo: repo, readme: readme); var sources = ["README.md": readme ?? ""]; sources.merge(manifests) { current, _ in current }; let findings = SecurityScanner.scan(sources: sources)
        progress(0.9, "Rapor hazırlanıyor")
        return Analysis(id: UUID(), repository: repo, readme: readme, manifests: manifests, files: files, languages: languages, releases: releases, analyzedAt: Date(), requirements: requirements, platforms: platforms, findings: findings, steps: steps)
    }
    private func parse(_ input: String) -> (owner: String, name: String)? { guard let url = URL(string: input.trimmingCharacters(in: .whitespacesAndNewlines)), url.host?.lowercased() == "github.com" else { return nil }; let p = url.pathComponents.filter { $0 != "/" }; guard p.count >= 2 else { return nil }; return (p[0], p[1].replacingOccurrences(of: ".git", with: "")) }
}
private struct TreeResponse: Decodable { let tree: [TreeItem]; struct TreeItem: Decodable { let path: String; let type: String; let size: Int? } }
private struct ReadmeResponse: Decodable { let content: String; var decodedContent: String? { Data(base64Encoded: content.replacingOccurrences(of: "\n", with: "")).flatMap { String(data: $0, encoding: .utf8) } } }
private struct ReleaseResponse: Decodable { let id: Int; let tagName: String; let name: String?; let htmlURL: URL; let prerelease: Bool; let assets: [Asset]; struct Asset: Decodable { let name: String; let browserDownloadURL: URL; let size: Int; enum CodingKeys: String, CodingKey { case name, browserDownloadURL = "browser_download_url", size } }; enum CodingKeys: String, CodingKey { case id, tagName = "tag_name", name, htmlURL = "html_url", prerelease, assets }; var model: Release { .init(id: id, tagName: tagName, name: name, htmlURL: htmlURL, assets: assets.map { .init(name: $0.name, browserDownloadURL: $0.browserDownloadURL, size: $0.size) }, prerelease: prerelease) } }

enum Detector {
    static func requirements(files: [RepoFile], text: String) -> [String] { var r: [String] = []; let p = Set(files.map { $0.path.lowercased() }); if p.contains("package.json") { r.append("Node.js ve proje paket yöneticisi") }; if p.contains("requirements.txt") || p.contains("pyproject.toml") { r.append("Python ve pip/uv") }; if p.contains("cargo.toml") { r.append("Rust ve Cargo") }; if p.contains("go.mod") { r.append("Go") }; if p.contains("dockerfile") || p.contains("compose.yaml") || p.contains("docker-compose.yml") { r.append("Docker") }; if p.contains("gemfile") { r.append("Ruby ve Bundler") }; if r.isEmpty { r.append("README içindeki gereksinimler doğrulanmalı") }; return r }
    static func platforms(files: [RepoFile], text: String, releases: [Release]) -> [String: String] { let lower = text.lowercased(); var result: [String: String] = [:]; for p in ["macOS ARM64", "macOS Intel", "Windows", "Linux"] { let key = p.lowercased().replacingOccurrences(of: " ", with: ""); let evidence = lower.contains(p.lowercased()) || releases.flatMap(\.assets).contains { $0.name.lowercased().contains(key) || (p == "Windows" && ($0.name.lowercased().contains(".exe") || $0.name.lowercased().contains(".msi"))) || (p == "Linux" && ($0.name.lowercased().contains("appimage") || $0.name.lowercased().contains(".deb"))) }; result[p] = evidence ? "Destek kanıtı bulundu" : "Bilgi yetersiz" }; return result }
    static func installSteps(files: [RepoFile], repo: Repository, readme: String?) -> [InstallStep] {
        let p = Set(files.map { $0.path.lowercased() })
        var steps = [InstallStep(title: "Depoyu indir", explanation: "Projeyi seçtiğiniz klasöre klonlayın.", command: "git clone \(repo.htmlURL.absoluteString)", expected: "Proje klasörü oluşturulur.", warning: nil)]
        steps.append(.init(title: "Proje klasörüne geç", explanation: "Sonraki komutları indirilen proje klasöründe çalıştırın.", command: "cd ./\(repo.name)", expected: "Terminal proje klasörüne geçer.", warning: nil))
        if p.contains("package.swift") {
            steps.append(.init(title: "Swift paketini derle", explanation: "Package.swift bulundu. Çalıştırılabilir ürün adını README ile doğrulayın.", command: "swift build -c release", expected: "Swift paketi derlenir.", warning: "Swift toolchain ve projenin desteklediği işletim sistemi gerekir."))
        }
        if p.contains("package-lock.json") {
            steps.append(.init(title: "Node bağımlılıklarını yükle", explanation: "package-lock.json bulunduğu için kilitli sürümleri kullanın.", command: "npm ci", expected: "Bağımlılıklar yüklenir.", warning: "Node.js sürümünü README ile karşılaştırın."))
        } else if p.contains("package.json") {
            steps.append(.init(title: "Node bağımlılıklarını yükle", explanation: "Paket yöneticisini README ile doğrulayın.", command: "npm install", expected: "Bağımlılıklar yüklenir.", warning: "Lockfile bulunmadığı için sürümler değişebilir."))
        }
        if p.contains("requirements.txt") { steps.append(.init(title: "Python bağımlılıklarını yükle", explanation: "Sanal ortam kullanmanız önerilir.", command: "python3 -m venv .venv && source .venv/bin/activate && pip install -r requirements.txt", expected: "Python paketleri yüklenir.", warning: nil)) }
        if p.contains("cargo.toml") { steps.append(.init(title: "Rust projesini derle", explanation: "Cargo manifesti bulundu.", command: "cargo build --release", expected: "Release derlemesi oluşur.", warning: nil)) }
        if p.contains("dockerfile") { steps.append(.init(title: "Docker imajını oluştur", explanation: "Dockerfile bulundu; komut README ile doğrulanmalıdır.", command: "docker build -t \(repo.name) .", expected: "Docker imajı oluşturulur.", warning: "Bu komut README'de farklı olabilir.")) }
        return steps
    }
}

enum SecurityScanner {
    static func scan(sources: [String: String]) -> [SecurityFinding] { var f: [SecurityFinding] = []; let patterns: [(String, Severity, String, String)] = [("sudo ", .medium, "Yönetici yetkisi isteyen komut", "Bu komut sistem genelinde değişiklik yapabilir."), ("curl ", .medium, "İnternetten içerik indiren komut", "İndirilen içeriği çalıştırmadan önce kaynağı doğrulayın."), ("rm -rf", .high, "Geniş kapsamlı silme komutu", "Hedef yolu doğrulamadan çalıştırmayın."), ("npm install", .low, "Paket lifecycle scriptleri çalışabilir", "Paketlerin kaynağını ve package.json scriptlerini inceleyin."), ("chmod +x", .medium, "Dosya izinlerini değiştiren komut", "Değişikliğin kapsamını doğrulayın.")]; for (file, source) in sources { for (needle, severity, title, detail) in patterns { if let range = source.range(of: needle, options: .caseInsensitive) { let line = source[..<range.lowerBound].filter(\.isNewline).count + 1; f.append(.init(severity: severity, file: file, line: line, title: title, detail: detail)) } } }; if sources.keys.contains(where: { $0.lowercased().hasSuffix(".env.example") }) { f.append(.init(severity: .info, file: ".env.example", line: nil, title: "Ortam değişkeni şablonu bulundu", detail: "Gerçek kimlik bilgilerini bu dosyaya koymayın.")) }; return f }
}
