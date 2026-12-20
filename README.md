<p align="center"><img src="docs/assets/repodoctor-icon.svg" width="76" alt="RepoDoctor ikonu"></p>

<h1 align="center">RepoDoctor</h1>
<p align="center"><strong>Koddan önce, netlik.</strong><br>Public GitHub depolarını anlamak, kurulumunu planlamak ve hataları çözmek için yerel çalışma alanı.</p>
<p align="center"><a href="https://tasarikofficial.github.io/RepoDoctor/">Ürün sitesi</a> · <a href="https://github.com/TasarikOfficial/RepoDoctor/releases/latest">İndir</a> · <a href="https://github.com/TasarikOfficial/RepoDoctor/issues">Hata bildir</a></p>

![RepoDoctor ürün akışı illüstrasyonu](docs/assets/repodoctor-overview.svg)

RepoDoctor; README, manifest, dosya ağacı, dil istatistikleri ve release bilgilerini okuyarak bir projeyi anlaşılır bir rapora dönüştürür. Analiz sırasında depo kodunu veya kurulum scriptlerini çalıştırmaz. Ücretli AI API anahtarı gerektirmez.

## Güncel kaynak sürümünde

- **Tek çalışma alanı:** mavi vurgulu ana ekran, son analizler ve rapor dışa aktarma.
- **Analiz sonrası kurulum:** numaralı adımlar, kopyalanabilir komutlar ve proje klasörüne geçiş.
- **Hazır paketler:** DMG, ZIP, EXE, MSI, AppImage, DEB, RPM ve TAR.GZ varlıklarını tanıma.
- **Paket yoksa kaynak rehberi:** projeye göre kurulum adımları.
- **Aynı sayfada hata yardımı:** terminal çıktısından yerel hata kütüphanesiyle olası neden ve çözüm bulma.
- **Güvenlik bulguları:** README ve manifestlerdeki riskli komut sinyallerini inceleme.
- **Yerel geçmiş:** Markdown/PDF raporları, sistem/açık/koyu görünüm ve azaltılmış hareket desteği.

> Görsel, ürün akışını anlatan bir illüstrasyondur. Bu bölüm güncel kaynak kodunu anlatır; yayınlanmış paketlerin özellikleri ilgili release notlarına göre değişebilir.

## İndir

| Platform | Deneyim | Paketler |
| --- | --- | --- |
| macOS 14+, Apple Silicon | SwiftUI uygulaması | [DMG](https://github.com/TasarikOfficial/RepoDoctor/releases/latest/download/RepoDoctor-macOS-arm64.dmg) · [ZIP](https://github.com/TasarikOfficial/RepoDoctor/releases/latest/download/RepoDoctor-macOS-arm64.zip) |
| Windows x64 | JSON raporu üreten CLI | [EXE](https://github.com/TasarikOfficial/RepoDoctor/releases/latest/download/RepoDoctor-windows-x64.exe) · [ZIP](https://github.com/TasarikOfficial/RepoDoctor/releases/latest/download/RepoDoctor-windows-x64.zip) |
| Linux x64 | JSON raporu üreten CLI | [DEB](https://github.com/TasarikOfficial/RepoDoctor/releases/latest/download/RepoDoctor-linux-x64.deb) · [TAR.GZ](https://github.com/TasarikOfficial/RepoDoctor/releases/latest/download/RepoDoctor-linux-x64.tar.gz) |

Windows ve Linux sürümleri komut satırı aracıdır. Native arayüz macOS içindir. macOS paketleri ad-hoc imzalıdır; Apple notarization içermez. CLI paketleri uyumlu Swift runtime ve sistem bağımlılıkları gerektirebilir.

## Nasıl kullanılır?

1. Public GitHub depo bağlantısını yapıştırın ve **Depoyu Analiz Et** düğmesine basın.
2. Proje özetini, gereksinimleri, platform sinyallerini ve hazır paketleri inceleyin.
3. Kurulum komutlarını projenin README dosyasıyla karşılaştırın.
4. Hata alırsanız çıktıyı analiz sayfasındaki **Birlikte çözelim** alanına yapıştırın.
5. Raporunuzu Markdown veya PDF olarak dışa aktarın.

Hata yardımı yerel kalıp eşleştirmesi kullanır; çevrimiçi AI araştırması yapmaz. Platform sinyalleri ve statik bulgular, güvenlik veya sorunsuz kurulum garantisi değildir. Terminalde çalıştırdığınız kurulum ve derleme komutları projenin scriptlerini çalıştırabilir.

## Kaynaktan derle

Swift 6 ve macOS Command Line Tools gerekir:

```sh
git clone https://github.com/TasarikOfficial/RepoDoctor.git
cd RepoDoctor
SDK_PATH="$(xcrun --sdk macosx --show-sdk-path)" ./build-app.sh
open RepoDoctor.app
```

CLI:

```sh
swift build -c release --product repodoctor
.build/release/repodoctor --help
.build/release/repodoctor https://github.com/TasarikOfficial/RepoDoctor
```

## Gizlilik ve sınırlar

GitHub analizleri ağ bağlantısı gerektirir; anonim API istek limitleri geçerlidir. Private repo desteği bulunmaz. Analiz geçmişi bu Mac'te, `~/Library/Application Support/RepoDoctor/history.json` içinde saklanır. Hata çıktısına token, şifre veya başka sırlar yapıştırmayın.

## Katkıda bulun

İşletim sistemi sürümünü, tekrarlama adımlarını ve sırları temizlenmiş hata çıktısını [Issues](https://github.com/TasarikOfficial/RepoDoctor/issues) üzerinden paylaşabilirsiniz. Ayrıntılar: [platform desteği](PLATFORM_SUPPORT.md).

## Lisans

[MIT](LICENSE) · Ömer / Tasarik
