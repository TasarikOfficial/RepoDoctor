import SwiftUI

@main
struct RepoDoctorApp: App {
    @StateObject private var model = AppModel()

    var body: some Scene {
        WindowGroup("RepoDoctor") { ContentView().environmentObject(model) }
            .defaultSize(width: 1180, height: 780)
            .commands { CommandGroup(replacing: .newItem) { Button("Yeni Analiz") { model.resetAnalysis() }.keyboardShortcut("n") } }
    }
}

enum AppSection: String, CaseIterable, Identifiable {
    case overview, newAnalysis, guide, errors, diagnostics, security, history, settings
    var id: String { rawValue }
    var title: LocalizedStringKey {
        switch self { case .overview: "Genel Bakış"; case .newAnalysis: "Yeni Analiz"; case .guide: "Kurulum Rehberi"; case .errors: "Hata Merkezi"; case .diagnostics: "Sistem Tanılama"; case .security: "Güvenlik Kontrolü"; case .history: "Analiz Geçmişi"; case .settings: "Ayarlar" }
    }
    var symbol: String {
        switch self { case .overview: "rectangle.grid.2x2"; case .newAnalysis: "plus.circle"; case .guide: "list.number"; case .errors: "stethoscope"; case .diagnostics: "desktopcomputer"; case .security: "checkmark.shield"; case .history: "clock.arrow.circlepath"; case .settings: "gearshape" }
    }
}

struct ContentView: View {
    @EnvironmentObject private var model: AppModel
    @State private var settingsPresented = false
    var body: some View {
        NavigationStack {
            ZStack {
                Color(nsColor: .windowBackgroundColor).ignoresSafeArea()
                DashboardView()
            }
            .toolbar {
                ToolbarItemGroup(placement: .primaryAction) {
                    if model.current != nil {
                        Button { model.resetAnalysis() } label: { Label("Yeni analiz", systemImage: "plus") }
                    }
                    Button { settingsPresented = true } label: { Label("Ayarlar", systemImage: "gearshape.fill") }
                }
            }
            .sheet(isPresented: $settingsPresented) {
                SettingsView()
                    .environmentObject(model)
                    .frame(minWidth: 720, minHeight: 620)
                    .presentationBackground(.regularMaterial)
            }
        }
        .frame(minWidth: 900, minHeight: 620)
        .preferredColorScheme(model.appearance.colorScheme)
        .environment(\.locale, Locale(identifier: model.language.rawValue))
        .tint(Color(red: 0.388, green: 0.400, blue: 0.945))
        .animation(.easeInOut(duration: 0.22), value: model.section)
    }

}
