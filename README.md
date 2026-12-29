# Arsiv Canavari

Arsiv Canavari is a free, local photo finder for macOS. It groups exact duplicates and visually similar images, including many RAW and PSD formats. Images are analyzed on your Mac and are not uploaded.

## Download

Download the app and source archive from [GitHub Releases](https://github.com/orcunedipoglu-dotcom/arsiv-canavari/releases), or get the DMG directly below.

- [macOS app DMG](https://github.com/orcunedipoglu-dotcom/arsiv-canavari/raw/refs/heads/main/downloads/Arsiv-Canavari-macOS.dmg)
- [DMG SHA-256](https://github.com/orcunedipoglu-dotcom/arsiv-canavari/raw/refs/heads/main/downloads/Arsiv-Canavari-macOS.dmg.sha256)

- Requires macOS 14 or later.
- The current app package is built for Apple Silicon (arm64).
- The app is not Developer ID signed or notarized. macOS may show a security warning when opening it.
- Verify the downloaded DMG or ZIP with its matching SHA-256 file.

## Features

- Verifies exact duplicates with SHA-256.
- Finds visually similar frames using small local previews.
- Supports common image formats, PSD, and RAW extensions supported by macOS previews.
- Lets you filter results by extension and sort groups and files by date or size.
- Protects RAW and PSD files from bulk selection by default.
- Moves selected files to a review folder or sends them to the macOS Trash after confirmation.
- Keeps scan history locally on the Mac.

See [HELP.md](HELP.md) for usage details and limitations.

## Build from source

Open this folder in Xcode or run:

```sh
./scripts/build-app.sh
./scripts/package-app.sh
```

The project uses Swift 6 and requires macOS 14 or later.

## License

This project is licensed under the GNU General Public License v3.0 only (GPL-3.0). See [LICENSE](LICENSE) for the full terms. You may use, modify, and redistribute it under those terms; distributed modified versions must also provide the corresponding source under GPL-3.0.

## Türkçe

# Arşiv Canavarı

Arşiv Canavarı, macOS için ücretsiz ve yerel çalışan bir fotoğraf bulucudur. Birebir kopyaları ve görsel olarak benzer kareleri gruplar; birçok RAW ve PSD biçimini de tarar. Görseller Mac’inde incelenir ve çevrimiçi yüklenmez.

## İndir

Uygulamayı ve kaynak arşivini [GitHub Releases](https://github.com/orcunedipoglu-dotcom/arsiv-canavari/releases) sayfasından indir veya DMG’yi doğrudan aşağıdan al.

- [macOS uygulama DMG’si](https://github.com/orcunedipoglu-dotcom/arsiv-canavari/raw/refs/heads/main/downloads/Arsiv-Canavari-macOS.dmg)
- [DMG SHA-256](https://github.com/orcunedipoglu-dotcom/arsiv-canavari/raw/refs/heads/main/downloads/Arsiv-Canavari-macOS.dmg.sha256)

- macOS 14 veya sonrası gerekir.
- Mevcut uygulama paketi Apple Silicon (arm64) için derlenmiştir.
- Uygulama Developer ID ile imzalanmamış ve notarize edilmemiştir. macOS açarken güvenlik uyarısı gösterebilir.
- İndirilen DMG veya ZIP’in bütünlüğünü ilgili SHA-256 dosyasıyla kontrol et.

## Özellikler

- Birebir kopyaları SHA-256 ile doğrular.
- Küçük yerel önizlemelerle görsel olarak benzer kareleri bulur.
- Yaygın görsel biçimlerinin yanı sıra macOS’un önizleme çıkarabildiği PSD ve RAW uzantılarını destekler.
- Sonuçları uzantıya göre seçmeye; grupları ve dosyaları tarihe veya boyuta göre sıralamaya izin verir.
- RAW ve PSD dosyalarını toplu seçimde varsayılan olarak korur.
- Seçilen dosyaları inceleme klasörüne taşır veya onaydan sonra macOS Çöp Sepeti’ne gönderir.
- Tarama geçmişini Mac’te yerel olarak tutar.

Kullanım ayrıntıları ve sınırlamalar için [HELP.md](HELP.md) dosyasına bak.

## Kaynaktan derleme

Bu klasörü Xcode ile aç veya şu komutları çalıştır:

```sh
./scripts/build-app.sh
./scripts/package-app.sh
```

Proje Swift 6 kullanır ve macOS 14 veya sonrası gerekir.

## Lisans

Bu proje yalnızca GNU Genel Kamu Lisansı 3.0 (GPL-3.0) ile lisanslanmıştır. Tam koşullar için [LICENSE](LICENSE) dosyasına bak. Yazılımı bu koşullarla kullanabilir, değiştirebilir ve dağıtabilirsin; dağıtılan değiştirilmiş sürümlerin karşılık gelen kaynak kodu da GPL-3.0 kapsamında sunulmalıdır.
