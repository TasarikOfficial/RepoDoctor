# RepoDoctor

🌐 Product page: [tasarikofficial.github.io/RepoDoctor](https://tasarikofficial.github.io/RepoDoctor/)

**Latest release: 1.2.0** · [Download releases](https://github.com/TasarikOfficial/RepoDoctor/releases/latest)

RepoDoctor, public GitHub depolarını kaynak kodu çalıştırmadan inceleyen native bir macOS uygulamasıdır. Türkçe odaklı arayüzü; proje teknolojilerini, manifestleri, README kurulum ipuçlarını, release dosyalarını, platform kanıtlarını, sistem araçlarını, statik güvenlik bulgularını ve terminal hatalarını anlaşılır hale getirir.

## Özellikler

- GitHub API üzerinden repo, README, dosya ağacı, diller ve release analizi
- Node, Python, Rust, Go, Docker ve diğer araçlar için salt okunur sistem tanılama
- Kanıta dayalı kurulum adımları ve kopyalama düğmeleri
- Terminal hata kalıpları: npm lockfile, Ollama 404, dyld/simdjson, mimari, izin ve eksik komut
- README/manifest statik güvenlik taraması
- Yerel analiz geçmişi ve Markdown/PDF rapor dışa aktarma
- Apple Silicon arm64; SwiftUI/AppKit; harici bağımlılık veya ücretli API yok

## Platform desteği

| Platform | Durum | Dağıtım |
| --- | --- | --- |
| macOS Apple Silicon | Destekleniyor | `RepoDoctor.app` / `.dmg` / `.zip` / arm64 |
| macOS Intel | Kaynaktan derlenebilir | Swift toolchain ile |
| Windows | CLI destekleniyor | `repodoctor.exe` GitHub Actions artifact’i |
| Linux | CLI destekleniyor | x64 `.deb` / `.tar.gz` |

Windows ve Linux’ta native macOS arayüzü yerine güvenli cross-platform CLI sunulur. CLI, public GitHub metadata’sını okur ve JSON raporu üretir; repository kodunu çalıştırmaz.

## Gereksinimler

- Apple Silicon Mac
- macOS 14 veya üzeri
- Swift 6 / Xcode Command Line Tools (kaynak koddan derleme için)
- İnternet bağlantısı (GitHub API analizi için)

## Çalıştırma

```sh
./build-app.sh
open RepoDoctor.app
```

GitHub Actions, etiketlenen her sürüm için macOS Apple Silicon `.dmg` ve `.zip`, Windows `.exe`/`.zip`, Linux `.deb`/`.tar.gz` paketleri üretir.

Xcode projesi yerine Swift Package kullanılır. `RepoDoctor.app`, build scriptinin bulunduğu kökte üretilir. GitHub'dan alınan içerik yalnızca veri olarak ayrıştırılır; hiçbir depo kodu veya kurulum scripti çalıştırılmaz.

## Güvenlik ve gizlilik

Uygulama private repo desteği veya dış AI servisi kullanmaz. Sistem tanılama sabit araç sürüm komutlarıyla sınırlıdır ve ortam değişkenlerindeki sırları okumaz. Analiz geçmişi `~/Library/Application Support/RepoDoctor/history.json` içinde yerel tutulur.

## Lisans

MIT lisansı için [LICENSE](LICENSE) dosyasına bakın.
