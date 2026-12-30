# Arsiv Canavari 1.1

Arsiv Canavari is a free, open-source photo duplicate finder for macOS. It finds byte-identical files and visually similar images, including supported RAW and PSD files. Analysis runs locally on your Mac; photos are not uploaded.

## Download

- [macOS DMG](https://github.com/orcunedipoglu-dotcom/arsiv-canavari/raw/refs/heads/main/downloads/Arsiv-Canavari-macOS.dmg)
- [DMG SHA-256](https://github.com/orcunedipoglu-dotcom/arsiv-canavari/raw/refs/heads/main/downloads/Arsiv-Canavari-macOS.dmg.sha256)
- [macOS ZIP](https://github.com/orcunedipoglu-dotcom/arsiv-canavari/raw/refs/heads/main/downloads/Arsiv-Canavari-macOS.zip)
- [Source code ZIP](https://github.com/orcunedipoglu-dotcom/arsiv-canavari/raw/refs/heads/main/downloads/Arsiv-Canavari-source-1.1.zip)
- [Source SHA-256](https://github.com/orcunedipoglu-dotcom/arsiv-canavari/raw/refs/heads/main/downloads/Arsiv-Canavari-source-1.1.zip.sha256)
- [All releases](https://github.com/orcunedipoglu-dotcom/arsiv-canavari/releases)

Requires macOS 14 or later. The current build targets Apple Silicon (arm64). It is not Developer ID signed or notarized, so macOS may show a security warning when opening it. Verify the DMG with its SHA-256 file.

## Features

- Confirms exact duplicates with SHA-256.
- Groups visually similar frames using small local previews.
- Supports common image formats and RAW/PSD files when macOS can create a preview.
- Filters results by extension and sorts by date or size.
- Protects RAW and PSD files in bulk selection by default.
- Moves selected files to a review folder or sends them to the macOS Trash after confirmation.
- Caches fingerprints locally to speed up repeat scans. External volumes use a lower concurrency limit.
- Keeps scan history locally on the Mac.

See [HELP.md](HELP.md) for instructions and limitations.

## Build from source

Open the project folder in Xcode or run:

```sh
./scripts/build-app.sh
./scripts/package-app.sh
```

The project uses Swift 6 and requires macOS 14 or later.

## License

GNU General Public License v3.0 only (GPL-3.0). See [LICENSE](LICENSE).

---

# Arşiv Canavarı 1.1

Arşiv Canavarı, macOS için ücretsiz ve açık kaynaklı bir fotoğraf kopyası bulucudur. İçeriği birebir aynı dosyaları ve görsel olarak benzer kareleri bulur; macOS'un önizleme oluşturabildiği RAW ve PSD dosyalarını da inceler. Analiz Mac’inde yerel olarak yapılır; fotoğraflar çevrimiçi yüklenmez.

## İndir

- [macOS DMG](https://github.com/orcunedipoglu-dotcom/arsiv-canavari/raw/refs/heads/main/downloads/Arsiv-Canavari-macOS.dmg)
- [DMG SHA-256](https://github.com/orcunedipoglu-dotcom/arsiv-canavari/raw/refs/heads/main/downloads/Arsiv-Canavari-macOS.dmg.sha256)
- [macOS ZIP](https://github.com/orcunedipoglu-dotcom/arsiv-canavari/raw/refs/heads/main/downloads/Arsiv-Canavari-macOS.zip)
- [Kaynak kodu ZIP’i](https://github.com/orcunedipoglu-dotcom/arsiv-canavari/raw/refs/heads/main/downloads/Arsiv-Canavari-source-1.1.zip)
- [Kaynak SHA-256](https://github.com/orcunedipoglu-dotcom/arsiv-canavari/raw/refs/heads/main/downloads/Arsiv-Canavari-source-1.1.zip.sha256)
- [Tüm sürümler](https://github.com/orcunedipoglu-dotcom/arsiv-canavari/releases)

macOS 14 veya sonrası gerekir. Güncel derleme Apple Silicon (arm64) içindir. Uygulama Developer ID ile imzalanmamış ve notarize edilmemiştir; macOS açarken güvenlik uyarısı gösterebilir. DMG bütünlüğünü SHA-256 dosyasıyla doğrulayabilirsin.

## Özellikler

- Birebir kopyaları SHA-256 ile doğrular.
- Küçük yerel önizlemelerle görsel olarak benzer kareleri gruplar.
- Yaygın görsel biçimlerini ve macOS'un önizleme oluşturabildiği RAW/PSD dosyalarını destekler.
- Sonuçları uzantıya göre filtreler, tarih veya boyuta göre sıralar.
- RAW ve PSD dosyalarını toplu seçimde varsayılan olarak korur.
- Seçilen dosyaları inceleme klasörüne taşır veya onaydan sonra macOS Çöp Sepeti'ne gönderir.
- Parmak izlerini yerel olarak önbelleğe alarak tekrar taramaları hızlandırır. Harici birimlerde eşzamanlı iş sayısı düşürülür.
- Tarama geçmişini Mac’te yerel olarak tutar.

Kullanım ve sınırlamalar için [HELP.md](HELP.md) dosyasına bak.

## Kaynaktan derleme

Proje klasörünü Xcode ile aç veya şu komutları çalıştır:

```sh
./scripts/build-app.sh
./scripts/package-app.sh
```

Proje Swift 6 kullanır ve macOS 14 veya sonrası gerekir.

## Lisans

Yalnızca GNU Genel Kamu Lisansı 3.0 (GPL-3.0). Ayrıntılar için [LICENSE](LICENSE) dosyasına bak.
