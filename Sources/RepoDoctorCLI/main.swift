import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

private enum RepoDoctorCLIMetadata {
    static let version = "1.2.2"
}

private struct Repository: Decodable {
    let fullName: String
    let description: String?
    let stars: Int
    let openIssues: Int
    let defaultBranch: String

    enum CodingKeys: String, CodingKey {
        case fullName = "full_name"
        case description
        case stars = "stargazers_count"
        case openIssues = "open_issues_count"
        case defaultBranch = "default_branch"
    }
}

private struct TreeResponse: Decodable {
    let tree: [TreeItem]
    struct TreeItem: Decodable { let path: String; let type: String }
}

private struct Release: Decodable { let tagName: String; enum CodingKeys: String, CodingKey { case tagName = "tag_name" } }

private struct Report: Encodable {
    let repository: String
    let description: String?
    let stars: Int
    let openIssues: Int
    let defaultBranch: String
    let fileCount: Int
    let releases: [String]
    let requirements: [String]
    let safety: String
}

private enum CLIError: LocalizedError {
    case invalidURL
    case requestFailed(Int)

    var errorDescription: String? {
        switch self {
        case .invalidURL: return "GitHub URL geçersiz. Örnek: https://github.com/owner/repository"
        case .requestFailed(let code): return "GitHub API isteği başarısız oldu (HTTP \(code))."
        }
    }
}

private struct GitHubClient {
    func get<T: Decodable>(_ path: String, as type: T.Type) async throws -> T {
        var request = URLRequest(url: URL(string: "https://api.github.com\(path)")!)
        request.setValue("RepoDoctorCLI/\(RepoDoctorCLIMetadata.version)", forHTTPHeaderField: "User-Agent")
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw CLIError.requestFailed((response as? HTTPURLResponse)?.statusCode ?? 0)
        }
        return try JSONDecoder().decode(T.self, from: data)
    }
}

@main
struct RepoDoctorCLI {
    static func main() async {
        do {
            let arguments = Array(CommandLine.arguments.dropFirst())
            if arguments.isEmpty || arguments.contains("--help") || arguments.contains("-h") {
                print("RepoDoctor \(RepoDoctorCLIMetadata.version) — safe public GitHub repository analyzer")
                print("Usage: repodoctor <https://github.com/owner/repository>")
                print("Options: --help, --version")
                return
            }
            if arguments.contains("--version") || arguments.contains("-v") {
                print(RepoDoctorCLIMetadata.version)
                return
            }
            guard let input = arguments.first, let parts = parse(input) else { throw CLIError.invalidURL }
            let client = GitHubClient()
            let repo: Repository = try await client.get("/repos/\(parts.owner)/\(parts.name)", as: Repository.self)
            let tree: TreeResponse = try await client.get("/repos/\(parts.owner)/\(parts.name)/git/trees/\(repo.defaultBranch)?recursive=1", as: TreeResponse.self)
            let releases: [Release] = (try? await client.get("/repos/\(parts.owner)/\(parts.name)/releases?per_page=10", as: [Release].self)) ?? []
            let names = Set(tree.tree.map { $0.path.lowercased() })
            var requirements: [String] = []
            if names.contains("package.json") { requirements.append("Node.js") }
            if names.contains("requirements.txt") || names.contains("pyproject.toml") { requirements.append("Python") }
            if names.contains("cargo.toml") { requirements.append("Rust/Cargo") }
            if names.contains("go.mod") { requirements.append("Go") }
            if names.contains("dockerfile") || names.contains("compose.yaml") || names.contains("docker-compose.yml") { requirements.append("Docker") }
            let report = Report(repository: repo.fullName, description: repo.description, stars: repo.stars, openIssues: repo.openIssues, defaultBranch: repo.defaultBranch, fileCount: tree.tree.filter { $0.type == "blob" }.count, releases: releases.map(\.tagName), requirements: requirements, safety: "Repository source and install scripts were not executed; only public GitHub metadata was read.")
            let encoder = JSONEncoder(); encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            print(String(data: try encoder.encode(report), encoding: .utf8)!)
        } catch {
            FileHandle.standardError.write(Data("RepoDoctor: \(error.localizedDescription)\n".utf8))
            Foundation.exit(1)
        }
    }

    private static func parse(_ value: String) -> (owner: String, name: String)? {
        guard let url = URL(string: value), url.host?.lowercased() == "github.com" else { return nil }
        let parts = url.pathComponents.filter { $0 != "/" }
        guard parts.count >= 2 else { return nil }
        return (parts[0], parts[1].replacingOccurrences(of: ".git", with: ""))
    }
}
