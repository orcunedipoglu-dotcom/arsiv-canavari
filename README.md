# Arşiv Canavarı

Mac için yerel fotoğraf kopyası tarayıcısı. SwiftUI ile yazılmıştır.

## Açma

`Arşiv Canavarı.app` paketini açın. Kaynak projeyi Xcode ile de açabilir veya Terminal'de proje klasöründen `./scripts/build-app.sh` ile uygulama paketini yeniden oluşturabilirsiniz.

## İlk sürüm kapsamı

- Kullanıcının tek taramada seçtiği birden fazla klasörün altındaki görüntü dosyalarını tarar.
- Dosya boyutu eşit olan adayları SHA-256 ile doğrular ve birebir kopyaları gruplar.
- RAW, JPEG, HEIC ve diğer destekli görüntüleri küçük yerel önizlemeler üzerinden görsel benzerlik için karşılaştırır.
- Birebir kopyalar ile görsel olarak benzer grupları ayrı gösterir; sonuç listesinde thumbnail, karşılaştırmada görsel, dosya yolu, format, çözünürlük ve boyut sunar.
- Benzerlik toleransı ayarlanabilir; daha sıkı eşik daha az aday, daha geniş eşik daha fazla aday getirir. Ayar 2–6 aralığındadır.
- Tarama ilerlemesini gösterir ve taramayı durdurmaya izin verir.
- İşaretlenen kopyaları inceleme klasörüne taşıyabilir veya onaydan sonra macOS Çöp Sepeti'ne gönderebilir.
- Özel Dock ikonu ve arayüzde macOS SF Symbols kullanır.
- Görsel analizini en fazla dört paralel işte yapar; gereksiz tam boyutlu görsel açılışını önler.
- Son 30 tamamlanmış tarama için yerel geçmiş tutar; geçmişten aynı klasörleri yeniden tarayabilir ve kayıtları silebilirsin.

Tarama yerel çalışır. Görsel benzerlik, 9×8 piksellik önizlemelerden üretilen perceptual hash ile aday eşleştirir; benzer sonuçlar kullanıcı tarafından incelenmelidir. Düşük çözünürlüklü önizleme üretilemeyen RAW dosyaları görsel benzerlik grubuna alınmaz. Apple Photos ve Lightroom kütüphanesine doğrudan tarama henüz yoktur. İnceleme klasörü taramadan hariç tutulur. Taşıma kalıcı silme yapmaz; Çöp Sepeti işlemi macOS’un geri alınabilir Çöp Sepeti akışını kullanır.

## Testler

`swift test` birebir kopya bulmayı, PNG/JPEG çapraz format benzerliğini, birden fazla klasör taramasını, geçmiş kayıtlarını, iptali, bozuk dosyaları ve büyük sentetik arşiv taramasını doğrular.

## Paylaşım paketi

Yerel bir ZIP ve SHA-256 kontrol dosyası oluşturmak için `./scripts/package-app.sh` çalıştır. Varsayılan paket ad-hoc imzalıdır ve geliştirme/deneme paylaşımı içindir. macOS Gatekeeper üzerinden sorunsuz dağıtım için Apple Developer ID ile imzalama ve notarizasyon gerekir. Bu çalışma alanında Developer ID kimliği veya notarizasyon profili bulunmadığından, burada üretilen ZIP noter onaylı dağıtım olarak sunulmamalıdır. Kaynak kodunu ücretsiz paylaşmak için GitHub gibi bir depo/Release sayfası kullanabilirsin; yükleme ve yayınlama bu betiğin dışında kalır.

Developer ID ile paket üretmek için `CODESIGN_IDENTITY` ortam değişkenini Keychain'deki imza kimliğine ayarla. Notarizasyon gönderimi ve Apple hesabı ayarları ayrıca tamamlanmalıdır.

