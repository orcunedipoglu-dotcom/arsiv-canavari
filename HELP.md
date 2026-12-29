# Arşiv Canavarı Yardım

**Sürüm:** 0.1 · **Yıl:** 2026

Arşiv Canavarı, seçtiğin klasörlerdeki aynı veya görsel olarak benzer fotoğrafları bulup gözden geçirmeni sağlar. Tarama Mac üzerinde yapılır; dosyalar çevrimiçi bir servise gönderilmez.

## İlk tarama

1. **Klasörleri Tara** düğmesine bas.
2. Bir veya daha fazla klasör seç. Alt klasörler de taranır.
3. Tarama ilerlemesini sol panelden izle. Uzun süren taramayı **Taramayı Durdur** ile durdurabilirsin.
4. Sonuçlar hazır olduğunda soldaki eşleşme grubunu seçerek fotoğrafları karşılaştır.

Gizli dosya ve klasörler taranmaz. **Arşiv Canavarı İnceleme** adlı klasör tarama dışında bırakılır.

## Eşleşme türleri

- **Birebir kopyalar:** Dosya boyutları eşit olan adaylar SHA-256 özetiyle doğrulanır. Dosya adları ve klasörleri farklı olsa da içerikleri aynıysa aynı grupta gösterilir.
- **Benzer kareler:** Fotoğrafların küçük önizlemelerinden görsel parmak izi çıkarılır. Farklı biçimde kaydedilmiş, yeniden boyutlandırılmış veya az miktarda değişmiş kareler burada görünebilir. Bu sonuçları silmeden veya taşımadan önce görselleri ve yolları kontrol et.

Uygulama JPEG, PNG, HEIC/HEIF, TIFF, GIF, PSD, WebP, AVIF ve diğer yaygın görüntü biçimlerinin yanı sıra ARW, CR2/CR3, DNG, NEF, RAF, RW2 ve benzeri RAW uzantılarını taramaya aday olarak alır. Gerçekten okunup karşılaştırılabilmesi, macOS'un dosyadan önizleme çıkarabilmesine bağlıdır. Önizlemesi oluşturulamayan dosya sonuçlara eklenmez.

## Benzerlik eşiği

Sol paneldeki **Benzerlik Toleransı** ayarı yalnızca görsel benzerlik eşleşmelerini etkiler. Değer 2 ile 6 arasındadır. Düşük değer daha sıkı eşleştirir ve sonuç sayısını azaltabilir; yüksek değer daha çok aday gösterir, alakasız eşleşme olasılığını artırabilir. Varsayılan değer 6'dır.

Eşiği değiştirdikten sonra **Yeniden Tara** düğmesine bas. Birebir kopya eşleşmeleri bu ayardan etkilenmez.

## Ayarlar

Sol alttaki **Ayarlar** düğmesi benzerlik eşiğini, arayüz dilini ve **RAW ve PSD dosyalarını toplu seçimde koru** tercihini değiştirmeni sağlar. Arayüz dili varsayılan olarak macOS sistem dilini izler; Türkçe ve İngilizce kullanılabilir, diğer dillerde Türkçe gösterilir. RAW/PSD koruması varsayılan olarak açıktır. Bu ayar açıkken tüm kopyaları toplu seçtiğinde RAW ve PSD dosyaları işaretlenmez. Ayar kapalı olsa bile bu dosyaları Çöp Sepeti'ne göndermeden önce uyarı gösterilir.

Üst menüdeki **Yardım → Arşiv Canavarı Hakkında** penceresinde uygulamanın sürüm ve yıl bilgisi ile “Yapay zeka ile kodlanmıştır.” notu bulunur.

Ana ekrandaki **Kopya Grupları** başlığının altındaki **Sıralama** menüsünden sonuç gruplarını ve içlerindeki dosyaları değiştirilme tarihine göre yeniden eskiye veya eskiden yeniye; boyuta göre büyükten küçüğe veya küçükten büyüğe sıralayabilirsin.

## Tarama geçmişi

Sol panelde **Tarama geçmişi** bölümünü açarak son 30 tamamlanan taramayı görebilirsin. Kayıtlar tarih, bulunan grup sayıları ve klasör yollarını içerir. Bir kayda basmak o klasörleri yeniden tarar; önceki eşleşme sonuçları veya görseller diske kaydedilmez. **Geçmişi Temizle** kayıtları bu Mac’ten kaldırır. İptal edilen veya başarısız taramalar geçmişe eklenmez.

## Kopyaları seçme

Bir grubu açıp kaldırmak istediğin dosyaların kartındaki seçim düğmesine bas. Uygulama her grupta en az bir fotoğrafın korunmasına izin verir.

Alt çubuktaki **Eşleşmeleri Seç** menüsünden **Tüm gruplardaki kopyaları seç** ile toplu seçim yapabilirsin. Seçim, her grupta en az bir dosyayı koruyacak şekilde hazırlanır. **Uzantıya göre seç** alt menüsünde taramada bulunan uzantılardan birini seçerek o biçimdeki kopyaları işaretleyebilirsin. Aynı uzantıya sahip dosyaların tamamı bir gruptaysa, en az biri korunur. **Seçimi temizle** seçili dosyaları kaldırır.

Benzer kareler kesin kopya olmayabilir. Toplu seçimi kullanırken de taşımadan veya Çöp Sepeti'ne göndermeden önce benzer sonuçları gözden geçir.

## Dosyaları taşıma veya Çöp Sepeti'ne gönderme

- **İncelemeye Taşı:** Bir hedef klasör seç. Seçili dosyalar o klasörün içindeki **Arşiv Canavarı İnceleme** klasörüne taşınır. Aynı adlı dosya varsa yeni dosya adı çakışmayı önleyecek biçimde değiştirilir. Bu işlem kalıcı silme yapmaz.
- **Çöp Sepeti:** İşlemden önce onay istenir. Dosyalar macOS Çöp Sepeti'ne gönderilir ve oradan geri alınabilir.

İşlem tamamlanınca ekrandaki sonuçlar güncellenir; tarama baştan çalıştırılmaz. Herhangi bir dosyayı Finder'da dışarıdan değiştirir veya taşırsan, sonuçları yenilemek için **Yeniden Tara** düğmesini kullan.

Üst başlık altında aktif kütüphaneyi oluşturan tarama klasörlerinin tam yolları görünür. Bir fotoğraf önizlemesine sağ tıklayarak **Klasörde Göster** ile Finder'da konumunu açabilir veya **Görüntüle** ile dosyayı varsayılan görüntüleyicide açabilirsin.

## Gizlilik ve kapsam

Fotoğraflar yerel olarak incelenir; uygulama görsel analizi için küçük önizlemeler kullanır. Apple Photos veya Lightroom kataloglarını doğrudan taramaz; bu uygulamalardaki fotoğraflara erişmek için Finder'da bulunan dosya klasörlerini seç.

Tarama geçmişi klasör yollarını macOS Application Support alanında yerel JSON dosyası olarak tutar. Fotoğraf verisi, önizleme, dosya içeriği veya EXIF bilgisi geçmişe yazılmaz.

## Sorun giderme

- **Hiç sonuç çıkmadı:** Seçtiğin klasörün fotoğraf dosyalarını içerdiğini ve uygulamanın klasöre erişebildiğini kontrol et.
- **Bir RAW dosyası görünmüyor:** macOS o dosya için önizleme üretememiş olabilir. Dosyayı desteklenen bir görüntü biçimine dışa aktarıp taramayı yeniden deneyebilirsin.
- **Benzer kare listesi fazla geniş:** Benzerlik eşiğini **Sıkı** konumuna alıp yeniden tara.
- **Sonuçlar değişti:** Klasörlerdeki dosyaları başka bir uygulama değiştirdiyse yeniden tarama, güncel listeyi oluşturur.
