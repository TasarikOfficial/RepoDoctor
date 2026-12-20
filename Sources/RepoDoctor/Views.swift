import SwiftUI
import AppKit

struct DashboardView: View {
    @EnvironmentObject private var model: AppModel
    var body: some View {
        ScrollView { VStack(alignment: .leading, spacing: 24) {
            HStack { VStack(alignment: .leading, spacing: 6) { if let current = model.current { Text(current.repository.fullName).font(.system(size: 28, weight: .bold)); Text(LocalizedStringKey("Gerçek depo içeriğine dayalı analiz raporu")).foregroundStyle(.secondary) } else { Text(LocalizedStringKey("Bir depoyu anlayın")).font(.system(size: 28, weight: .bold)); Text(LocalizedStringKey("GitHub bağlantısını yapıştırın; RepoDoctor kurulumu ve uyumluluğu kanıta dayalı olarak incelesin.")).foregroundStyle(.secondary) } }; Spacer(); if let current = model.current { HStack { Button("Markdown") { ReportExporter.saveMarkdown(current) }.buttonStyle(.bordered); Button("PDF") { ReportExporter.savePDF(current) }.buttonStyle(.bordered) } } }
            if model.current == nil { AnalysisInputCard() } else { ReportView(analysis: model.current!) }
            if !model.history.isEmpty { VStack(alignment: .leading, spacing: 12) { Text("Son analizler").font(.title3.bold()); ForEach(model.history.prefix(4)) { item in HistoryRow(item: item).onTapGesture { model.select(item) } } } }
        }.padding(34).frame(maxWidth: 1000, alignment: .leading) }
    }
}

struct AnalysisInputCard: View {
    @EnvironmentObject private var model: AppModel
    var body: some View { VStack(alignment: .leading, spacing: 16) { Label("Yeni GitHub analizi", systemImage: "magnifyingglass.circle.fill").font(.title2.bold()); TextField("https://github.com/owner/repository", text: $model.urlText).textFieldStyle(.roundedBorder).font(.system(.body, design: .monospaced)).onSubmit { model.analyze() }; HStack { Button { if let value = NSPasteboard.general.string(forType: .string), value.contains("github.com") { model.urlText = value } } label: { Label("Panodan yapıştır", systemImage: "doc.on.clipboard") }.buttonStyle(.bordered); Spacer(); if model.isAnalyzing { Button("İptal", role: .cancel) { model.cancelAnalysis() }.buttonStyle(.bordered) } else { Button { model.analyze() } label: { Label("Depoyu Analiz Et", systemImage: "arrow.right.circle.fill") }.buttonStyle(.borderedProminent).disabled(model.urlText.isEmpty) } }; if model.isAnalyzing { ProgressView(value: model.progress) { Text(model.progressMessage) }.tint(.indigo) }; if let error = model.errorMessage { Label(error, systemImage: "exclamationmark.triangle.fill").foregroundStyle(.red).padding(12).background(.red.opacity(0.08), in: RoundedRectangle(cornerRadius: 8)) } }.cardStyle() }
}

struct ReportView: View { let analysis: Analysis
    var body: some View { VStack(alignment: .leading, spacing: 18) { HStack { Stat(title: "Yıldız", value: analysis.repository.stars.formatted(), icon: "star.fill", color: .orange); Stat(title: "Dosya", value: analysis.files.filter { $0.type == "file" }.count.formatted(), icon: "doc", color: .blue); Stat(title: "Release", value: analysis.releases.count.formatted(), icon: "shippingbox", color: .green); Stat(title: "Bulgu", value: analysis.findings.count.formatted(), icon: "shield", color: analysis.findings.isEmpty ? Color.green : Color.yellow) }; VStack(alignment: .leading, spacing: 8) { Text("Proje özeti").font(.title3.bold()); Text(analysisSummary).fixedSize(horizontal: false, vertical: true) }.cardStyle(); HStack(alignment: .top, spacing: 14) { VStack(alignment: .leading) { Text("Gereksinimler").font(.headline); ForEach(analysis.requirements, id: \.self) { Label($0, systemImage: "checkmark.circle").foregroundStyle(.secondary) } }.cardStyle(); VStack(alignment: .leading) { Text("Platform uyumluluğu").font(.headline); ForEach(analysis.platforms.sorted(by: { $0.key < $1.key }), id: \.key) { key, value in HStack { Text(key); Spacer(); Text(value).font(.caption).foregroundStyle(value == "Bilgi yetersiz" ? Color.secondary : Color.green) } } }.cardStyle() }; ReleaseList(releases: analysis.releases); if analysis.releases.isEmpty { ReleaseHelpCard(repository: analysis.repository) } }.frame(maxWidth: .infinity, alignment: .leading) }
    private var analysisSummary: String { let tech = analysis.languages.keys.sorted().joined(separator: ", "); let distribution = analysis.releases.flatMap(\.assets).filter { asset in [".dmg", ".pkg", ".app.zip"].contains { asset.name.lowercased().hasSuffix($0) } }; return "Bu depo \(tech.isEmpty ? "belirlenemeyen teknolojiler" : tech) kullanıyor. \(analysis.repository.description ?? "Depo açıklaması bulunmuyor.") \(distribution.isEmpty ? "Hazır macOS dağıtımı için release varlığı ayrıca doğrulanmalı." : "Release bölümünde macOS dağıtımına benzeyen dosyalar bulundu.")" }
}

struct ReleaseHelpCard: View {
    let repository: Repository
    private var releaseCommand: String { "gh release create v1.0.0 RepoDoctor-macOS-arm64.dmg RepoDoctor-macOS-arm64.zip --repo \(repository.fullName) --title \"RepoDoctor v1.0.0\" --generate-notes" }
    private var tagCommand: String { "git tag v1.0.0 && git push origin v1.0.0" }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Release bulunamadı", systemImage: "shippingbox.circle.fill").font(.title3.bold()).foregroundStyle(.orange)
            Text("Bu depoda henüz GitHub Release görünmüyor. Önce bir tag oluşturun, ardından build dosyalarını release’e yükleyin.").foregroundStyle(.secondary)
            Text("1. Sürüm etiketi oluştur") .font(.headline)
            commandRow(tagCommand)
            Text("2. Dosyaları release’e yükle") .font(.headline)
            commandRow(releaseCommand)
            Text("Komutlar çalıştırılmaz; yalnızca yol gösterme amaçlıdır. Dosya adlarını kendi ürettiğiniz paketlerle değiştirin.").font(.caption).foregroundStyle(.secondary)
        }.cardStyle()
    }

    private func commandRow(_ command: String) -> some View {
        HStack(alignment: .top) { Text(command).font(.system(.caption, design: .monospaced)).textSelection(.enabled); Spacer(); CopyButton(text: command) }
            .padding(10).background(Color.black.opacity(0.15), in: RoundedRectangle(cornerRadius: 8))
    }
}

struct ReleaseList: View {
    let releases: [Release]
    var body: some View {
        if !releases.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text("Hazır dağıtımlar").font(.title3.bold())
                ForEach(releases.prefix(3)) { release in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(release.name ?? release.tagName).font(.headline)
                            Spacer()
                            Button("GitHub'da aç") { NSWorkspace.shared.open(release.htmlURL) }.buttonStyle(.link)
                        }
                        ForEach(release.assets.filter { asset in
                            [".dmg", ".pkg", ".zip", ".exe", ".msi", ".appimage", ".deb"].contains { asset.name.lowercased().hasSuffix($0) }
                        }.prefix(5), id: \.self) { asset in
                            Link(destination: asset.browserDownloadURL) {
                                Label("\(asset.name) • \(ByteCountFormatter.string(fromByteCount: Int64(asset.size), countStyle: .file))", systemImage: "arrow.down.circle")
                            }.font(.caption)
                        }
                    }.cardStyle()
                }
            }
        }
    }
}
struct Stat: View { let title: String; let value: String; let icon: String; let color: Color; var body: some View { VStack(alignment: .leading) { Label(title, systemImage: icon).foregroundStyle(color).font(.caption); Text(value).font(.title2.bold()) }.frame(maxWidth: .infinity, alignment: .leading).cardStyle() } }
struct HistoryRow: View { let item: Analysis; var body: some View { HStack { Image(systemName: "shippingbox").font(.title3).foregroundStyle(.indigo); VStack(alignment: .leading) { Text(item.repository.fullName).font(.headline); Text(item.repository.description ?? "Açıklama yok").lineLimit(1).foregroundStyle(.secondary) }; Spacer(); Text(item.analyzedAt.formatted(date: .abbreviated, time: .shortened)).font(.caption).foregroundStyle(.secondary); Image(systemName: "chevron.right").foregroundStyle(.tertiary) }.cardStyle() } }

struct GuideView: View { @EnvironmentObject private var model: AppModel; var body: some View { Page(title: "Kurulum Rehberi", subtitle: "Manifest ve README kanıtlarına dayalı adımlar") { if let analysis = model.current { ForEach(Array(analysis.steps.enumerated()), id: \.element.id) { i, step in VStack(alignment: .leading, spacing: 10) { Label("Adım \(i + 1)  \(step.title)", systemImage: "(i + 1).circle.fill").font(.headline); Text(step.explanation).foregroundStyle(.secondary); if let command = step.command { HStack { Text(command).font(.system(.body, design: .monospaced)); Spacer(); CopyButton(text: command) } .padding(12).background(Color.black.opacity(0.18), in: RoundedRectangle(cornerRadius: 8)) }; Text("Beklenen: \(step.expected)").font(.caption).foregroundStyle(.green); if let warning = step.warning { Label(warning, systemImage: "exclamationmark.triangle").font(.caption).foregroundStyle(.orange) } }.cardStyle() } } else { EmptyState(text: "Kurulum adımlarını görmek için önce bir depo analiz edin.", symbol: "list.number") } } } }
struct ErrorCenterView: View {
    @State private var input = ""
    @State private var result: ErrorDiagnosis?
    @State private var history: [String] = []
    private let historyKey = "RepoDoctor.errorHistory"
    var body: some View {
        Page(title: "Hata Merkezi", subtitle: "Terminal çıktısını yapıştırın; tanı kütüphanesi olası nedeni açıklasın") {
            TextEditor(text: $input).font(.system(.body, design: .monospaced)).frame(minHeight: 160).padding(8).overlay(RoundedRectangle(cornerRadius: 10).stroke(.secondary.opacity(0.25)))
            Button("Hatayı analiz et") { guard !input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }; result = ErrorLibrary.diagnose(input); history.insert(input, at: 0); history = Array(history.prefix(10)); saveHistory() }.buttonStyle(.borderedProminent)
            if let result { VStack(alignment: .leading, spacing: 8) { Label(result.category, systemImage: "stethoscope").font(.title3.bold()); Text(result.explanation); Text("Öneri: \(result.action)").foregroundStyle(.secondary); if let command = result.command { HStack { Text(command).font(.system(.body, design: .monospaced)); Spacer(); CopyButton(text: command) }.padding(10).background(.black.opacity(0.15), in: RoundedRectangle(cornerRadius: 8)) }; Text("Güven düzeyi: \(result.confidence)").font(.caption).foregroundStyle(.secondary) }.cardStyle() }
            if !history.isEmpty { VStack(alignment: .leading, spacing: 8) { HStack { Text("Geçmiş hatalar").font(.headline); Spacer(); Button("Temizle", role: .destructive) { history = []; saveHistory() }.buttonStyle(.borderless) }; ForEach(Array(history.enumerated()), id: \.offset) { index, item in Button { input = item; result = ErrorLibrary.diagnose(item) } label: { Text(item).lineLimit(2).font(.caption.monospaced()).frame(maxWidth: .infinity, alignment: .leading) }.buttonStyle(.plain).padding(8).background(.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 6)); if index < history.count - 1 { Divider() } } }.cardStyle() }
        }.task { loadHistory() }
    }
    private func loadHistory() { guard let data = UserDefaults.standard.data(forKey: historyKey), let items = try? JSONDecoder().decode([String].self, from: data) else { return }; history = items }
    private func saveHistory() { if let data = try? JSONEncoder().encode(history) { UserDefaults.standard.set(data, forKey: historyKey) } }
}
struct ErrorDiagnosis { let category: String; let explanation: String; let action: String; let command: String?; let confidence: String }
enum ErrorLibrary {
    static func diagnose(_ text: String) -> ErrorDiagnosis {
        let l = text.lowercased()
        let entries: [(Bool, ErrorDiagnosis)] = [
            (l.contains("zsh:") || l.contains("zsh error"), .init(category: "Zsh hatası", explanation: "Zsh terminali yazdığınız komutu çalıştırırken bir hata yakaladı. Bu çoğunlukla eksik araç, yanlış klasör veya PATH ayarıyla ilgilidir.", action: "Hata metninin tamamını, kullandığınız komutla birlikte buraya yapıştırın. Önce pwd, which <komut> ve echo $PATH çıktılarını kontrol edin; rastgele sudo kullanmayın.", command: "pwd && which <komut> && echo $PATH", confidence: "Yüksek")),
            (l.contains("command not found"), .init(category: "Eksik araç", explanation: "Terminal aradığı çalıştırılabilir dosyayı PATH üzerinde bulamadı.", action: "Aracın kurulu olup olmadığını ve PATH ayarını kontrol edin.", command: "which <komut>", confidence: "Yüksek")),
            (l.contains("npm ci") && l.contains("lock"), .init(category: "npm lockfile uyumsuzluğu", explanation: "package.json ile lockfile eşleşmiyor veya lockfile sürümü desteklenmiyor.", action: "Node/npm sürümünü ve lockfile'ın aynı depoya ait olduğunu doğrulayın.", command: "npm install --package-lock-only", confidence: "Yüksek")),
            (l.contains("module not found") || l.contains("modulenotfounderror"), .init(category: "Python modülü eksik", explanation: "Python çalışırken istenen modülü bulamadı.", action: "Doğru sanal ortamı etkinleştirin ve proje bağımlılıklarını yükleyin.", command: "python3 -m pip install -r requirements.txt", confidence: "Yüksek")),
            (l.contains("ollama") && l.contains("404"), .init(category: "Ollama model bulunamadı", explanation: "İstenen model yerel Ollama kurulumunda yüklü değil veya model adı hatalı.", action: "Sunucuyu, model adını ve yüklü modelleri kontrol edin.", command: "ollama list && ollama serve", confidence: "Yüksek")),
            (l.contains("connection refused"), .init(category: "Bağlantı reddedildi", explanation: "Hedef servis belirtilen portta dinlemiyor olabilir.", action: "Servisin çalıştığını ve port ayarını kontrol edin.", command: "lsof -nP -iTCP:<port> -sTCP:LISTEN", confidence: "Orta")),
            (l.contains("address already in use") || l.contains("port already in use"), .init(category: "Port kullanımda", explanation: "Başka bir işlem aynı portu kullanıyor.", action: "Portu kullanan işlemi bulun veya proje yapılandırmasındaki portu değiştirin.", command: "lsof -nP -iTCP:<port> -sTCP:LISTEN", confidence: "Yüksek")),
            (l.contains("permission denied"), .init(category: "İzin hatası", explanation: "İşlem hedef dosyaya veya klasöre yazma/çalıştırma iznine sahip değil.", action: "Hedefin sahipliğini ve yazılabilirliğini kontrol edin; rastgele sudo kullanmayın.", command: "ls -ld <klasör>", confidence: "Orta")),
            (l.contains("libsimdjson") || l.contains("dyld"), .init(category: "Dinamik kütüphane / ABI", explanation: "Çalıştırılabilir dosya beklediği dylib sürümünü bulamıyor; paket ve Node.js ABI uyumsuzluğu olabilir.", action: "Homebrew paketini ve bağımlılıkları doğrulayın; farklı dylib sürümlerine sembolik link vermeyin.", command: "brew info simdjson && otool -L <çalıştırılabilir>", confidence: "Yüksek")),
            (l.contains("bad cpu type") || l.contains("architecture mismatch") || l.contains("exec format"), .init(category: "Mimari uyumsuzluğu", explanation: "İkili dosya mevcut Mac mimarisiyle uyumlu olmayabilir.", action: "Dosyanın mimarisini ve gerekirse Rosetta gereksinimini doğrulayın.", command: "file <dosya> && uname -m", confidence: "Yüksek")),
            (l.contains("no space left on device"), .init(category: "Disk alanı yetersiz", explanation: "Hedef diskte işlem için yeterli boş alan yok.", action: "Boş alanı ve büyük geçici dosyaları kontrol edin; silme işleminden önce hedefi doğrulayın.", command: "df -h", confidence: "Yüksek")),
            (l.contains("xcode") && l.contains("command line tools"), .init(category: "Xcode araçları eksik", explanation: "Derleme için gereken Command Line Tools bulunamıyor.", action: "xcode-select yolunu ve araç kurulumunu kontrol edin.", command: "xcode-select -p", confidence: "Yüksek")),
            (l.contains("git clone") && (l.contains("could not resolve") || l.contains("repository not found")), .init(category: "Git clone başarısız", explanation: "Repo adresi, ağ bağlantısı veya erişim durumu sorunlu olabilir.", action: "URL'yi, DNS bağlantısını ve deponun public olduğunu kontrol edin.", command: "git ls-remote <url>", confidence: "Orta")),
            (l.contains("docker") && (l.contains("daemon") || l.contains("is the docker daemon running")), .init(category: "Docker daemon kapalı", explanation: "Docker CLI arka plandaki daemon'a ulaşamıyor.", action: "Docker Desktop/daemon durumunu kontrol edin.", command: "docker info", confidence: "Yüksek"))
        ]
        return entries.first(where: { $0.0 })?.1 ?? .init(category: "Genel hata", explanation: "Bu çıktı tanı kütüphanesindeki kesin kalıplarla eşleşmedi.", action: "Komutun tamamını, işletim sistemi sürümünü ve ilgili manifesti birlikte inceleyin.", command: nil, confidence: "Düşük")
    }
}

struct DiagnosticsView: View { @EnvironmentObject private var model: AppModel; @State private var disks: [DiskInfo] = []; var body: some View { Page(title: "Sistem Tanılama", subtitle: "Salt okunur, zaman aşımı sınırlı araç kontrolleri") { Button("Kontrolleri çalıştır") { model.runDiagnostics(); disks = DiskService().mountedDisks() }.buttonStyle(.borderedProminent); if model.diagnostics.isEmpty { EmptyState(text: "Henüz kontrol yapılmadı.", symbol: "desktopcomputer") } else { LazyVGrid(columns: [GridItem(.adaptive(minimum: 250))]) { ForEach(model.diagnostics) { item in VStack(alignment: .leading, spacing: 8) { HStack { Image(systemName: item.installed ? "checkmark.circle.fill" : "minus.circle").foregroundStyle(item.installed ? .green : .secondary); Text(item.name).font(.headline); Spacer() }; Text(item.version ?? "Kurulu değil").font(.caption).foregroundStyle(.secondary); if let path = item.path { Text(path).font(.caption2).foregroundStyle(.tertiary) } }.cardStyle() } } }; if !disks.isEmpty { VStack(alignment: .leading, spacing: 10) { Text("Bağlı diskler").font(.title3.bold()); ForEach(disks) { disk in HStack { Image(systemName: disk.writable ? "externaldrive.fill.badge.checkmark" : "externaldrive.fill.badge.xmark").foregroundStyle(disk.writable ? .green : .red); VStack(alignment: .leading) { Text(disk.name).font(.headline); Text(disk.mountPoint.path).font(.caption.monospaced()).foregroundStyle(.secondary) }; Spacer(); Text("\(disk.freeDescription) boş • \(disk.fileSystem)").font(.caption).foregroundStyle(.secondary) } .cardStyle() } } } } } }
struct SecurityView: View { @EnvironmentObject private var model: AppModel; var body: some View { Page(title: "Güvenlik Kontrolü", subtitle: "Bu sonuçlar statik incelemedir; depo güvenli ilan edilmez.") { if let analysis = model.current, !analysis.findings.isEmpty { ForEach(analysis.findings) { f in HStack(alignment: .top) { Image(systemName: f.severity == .high ? "exclamationmark.octagon.fill" : "exclamationmark.triangle.fill").foregroundStyle(f.severity == .high ? .red : .orange); VStack(alignment: .leading) { Text(f.title).font(.headline); Text("\(f.file)\(f.line.map { ":\($0)" } ?? "")").font(.caption.monospaced()).foregroundStyle(.secondary); Text(f.detail) } }.cardStyle() } } else { EmptyState(text: model.current == nil ? "Önce bir depo analiz edin." : "Statik incelemede işaretlenen bulgu yok.", symbol: "checkmark.shield") } } } }
struct HistoryView: View { @EnvironmentObject private var model: AppModel; var body: some View { Page(title: "Analiz Geçmişi", subtitle: "Yerel olarak saklanan analizler") { if model.history.isEmpty { EmptyState(text: "Henüz analiz yok.", symbol: "clock.arrow.circlepath") } else { ForEach(model.history) { item in HistoryRow(item: item).onTapGesture { model.select(item) } }; Button("Geçmişi temizle", role: .destructive) { model.deleteHistory() }.buttonStyle(.bordered) } } } }
struct SettingsView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var question = ""
    @State private var diagnosis: ErrorDiagnosis?
    @State private var isResearching = false

    var body: some View {
        Page(title: "Ayarlar", subtitle: "Kişiselleştirme, kurulum, release ve destek tek yerde") {
            VStack(alignment: .leading, spacing: 12) {
                Label("Kişiselleştir", systemImage: "slider.horizontal.3").font(.title3.bold())
                Picker("Dil", selection: Binding(get: { model.language }, set: { model.language = $0 })) {
                    ForEach(AppLanguage.allCases, id: \.self) { Text($0.title).tag($0) }
                }.pickerStyle(.segmented)
                Picker("Görünüm", selection: Binding(get: { model.appearance }, set: { model.appearance = $0 })) {
                    ForEach(AppAppearance.allCases, id: \.self) { Text($0 == .system ? "Sistem" : ($0 == .light ? "Açık" : "Koyu")).tag($0) }
                }.pickerStyle(.segmented)
            }.cardStyle()

            VStack(alignment: .leading, spacing: 12) {
                Label("Kurulum ve release", systemImage: "shippingbox.fill").font(.title3.bold())
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Varsayılan kurulum hedefi").font(.headline)
                        Text(model.installationPath.isEmpty ? "Henüz klasör seçilmedi" : model.installationPath).font(.caption.monospaced()).foregroundStyle(.secondary).lineLimit(1)
                    }
                    Spacer()
                    Button("Klasör seç") { chooseFolder() }.buttonStyle(.bordered)
                }
                if let analysis = model.current {
                    let assets = analysis.releases.flatMap(\.assets).filter { asset in [".dmg", ".pkg", ".zip", ".appimage", ".deb", ".exe", ".msi"].contains { suffix in asset.name.lowercased().hasSuffix(suffix) } }
                    Label(assets.isEmpty ? "Bu analizde indirilebilir release bulunamadı" : "\(assets.count) indirilebilir release bulundu", systemImage: assets.isEmpty ? "questionmark.circle" : "checkmark.circle.fill")
                        .foregroundStyle(assets.isEmpty ? .orange : .green)
                    if !analysis.steps.isEmpty { Text("Kurulum rehberinde \(analysis.steps.count) adım hazır.").font(.caption).foregroundStyle(.secondary) }
                    if let release = analysis.releases.first { Button("Son release'i GitHub'da aç") { NSWorkspace.shared.open(release.htmlURL) }.buttonStyle(.link) }
                } else {
                    Text("Release ve kurulum durumunu görmek için önce bir GitHub deposu analiz edin.").font(.caption).foregroundStyle(.secondary)
                }
            }.cardStyle()

            VStack(alignment: .leading, spacing: 12) {
                Label("Bir sorun mu var?", systemImage: "questionmark.bubble.fill").font(.title3.bold())
                Text("Zsh veya terminal hatası aldıysanız, hata metninin tamamını kopyalayıp buraya yapıştırın. RepoDoctor inceleyip size ne yapacağınızı anlatır.").font(.subheadline).foregroundStyle(.secondary)
                TextEditor(text: $question).font(.system(.body, design: .monospaced)).frame(minHeight: 120).padding(8).overlay(RoundedRectangle(cornerRadius: 10).stroke(.secondary.opacity(0.25)))
                Button { researchQuestion() } label: { Label(isResearching ? "İnceleniyor..." : "İncele ve çözümü göster", systemImage: isResearching ? "ellipsis.circle" : "wand.and.stars") }.buttonStyle(.borderedProminent).disabled(isResearching || question.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                if isResearching { HStack(spacing: 10) { ProgressView().controlSize(.small); Text("Hata metnini okuyorum ve olası çözümü araştırıyorum...").foregroundStyle(.secondary) }.padding(12).background(.indigo.opacity(0.08), in: RoundedRectangle(cornerRadius: 10)) }
                if let diagnosis { VStack(alignment: .leading, spacing: 8) { Label("RepoDoctor", systemImage: "sparkles").font(.headline).foregroundStyle(.indigo); Text(diagnosis.category == "Zsh hatası" ? "Zsh hatasını anladım. Hata metninin tamamını kopyalayıp buraya göndermeniz çok iyi oldu; şimdi uygulanabilir çözümü aşağıya yazıyorum." : "Hatanızı inceledim; olası nedeni ve çözüm adımlarını aşağıya yazıyorum."); Text(diagnosis.explanation); Text(String("Ne yapmalısınız: " + diagnosis.action)).foregroundStyle(.secondary); if let command = diagnosis.command { HStack { Text(command).font(.system(.body, design: .monospaced)); Spacer(); CopyButton(text: command) }.padding(10).background(.black.opacity(0.15), in: RoundedRectangle(cornerRadius: 8)) }; Text(String("Güven düzeyi: " + diagnosis.confidence)).font(.caption).foregroundStyle(.secondary) }.padding(14).background(.green.opacity(0.08), in: RoundedRectangle(cornerRadius: 10)) }
            }.cardStyle()

            VStack(alignment: .leading, spacing: 8) {
                Label("Uygulama", systemImage: "info.circle").font(.title3.bold())
                Text("\(RepoDoctorMetadata.productName) \(RepoDoctorMetadata.version) • SwiftUI native macOS • Apple Silicon").foregroundStyle(.secondary)
                Text("Analiz verileri yalnızca bu Mac'te saklanır. Kaynak kod çalıştırılmaz; GitHub içeriği veri olarak okunur.").font(.caption).foregroundStyle(.secondary)
            }.cardStyle()
        }
        .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Kapat") { dismiss() } } }
    }

    private func researchQuestion() {
        let input = question
        diagnosis = nil
        isResearching = true
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 650_000_000)
            guard !Task.isCancelled else { return }
            diagnosis = ErrorLibrary.diagnose(input)
            isResearching = false
        }
    }

    private func chooseFolder() {
        let panel = NSOpenPanel(); panel.canChooseDirectories = true; panel.canChooseFiles = false; panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url { model.installationPath = url.path }
    }
}

struct Page<Content: View>: View { let title: LocalizedStringKey; let subtitle: LocalizedStringKey; @ViewBuilder let content: Content; var body: some View { ScrollView { VStack(alignment: .leading, spacing: 20) { Text(title).font(.system(size: 28, weight: .bold)); Text(subtitle).foregroundStyle(.secondary); content }.padding(34).frame(maxWidth: 1000, alignment: .leading) } } }
struct EmptyState: View { let text: String; let symbol: String; var body: some View { VStack(spacing: 12) { Image(systemName: symbol).font(.system(size: 38)).foregroundStyle(.secondary); Text(text).foregroundStyle(.secondary) }.frame(maxWidth: .infinity).padding(50) } }
struct CopyButton: View { let text: String; @State private var copied = false; var body: some View { Button { NSPasteboard.general.clearContents(); NSPasteboard.general.setString(text, forType: .string); copied = true; DispatchQueue.main.asyncAfter(deadline: .now() + 1.3) { copied = false } } label: { Label(copied ? "Kopyalandı" : "Kopyala", systemImage: copied ? "checkmark" : "doc.on.doc") }.buttonStyle(.borderless).foregroundStyle(copied ? .green : .secondary) } }
private struct PremiumCardModifier: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hovering = false
    func body(content: Content) -> some View {
        content
            .padding(18)
            .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(hovering ? Color(red: 0.388, green: 0.400, blue: 0.945).opacity(0.45) : .primary.opacity(0.07), lineWidth: hovering ? 1.2 : 1))
            .shadow(color: .black.opacity(hovering ? 0.16 : 0.08), radius: hovering ? 16 : 8, y: hovering ? 8 : 4)
            .scaleEffect(hovering && !reduceMotion ? 1.008 : 1)
            .onHover { value in
                if reduceMotion { hovering = value } else { withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) { hovering = value } }
            }
    }
}
extension View { func cardStyle() -> some View { modifier(PremiumCardModifier()) } }
