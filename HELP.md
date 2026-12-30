# Arsiv Canavari Help

**Version:** 1.1 · **Year:** 2026

Arsiv Canavari finds exact duplicates and visually similar photos in folders you choose. Scanning runs on your Mac; files are not sent to an online service.

## First scan

1. Select **Scan Folders**.
2. Choose one or more folders. Their subfolders are included.
3. Follow progress in the sidebar. Stop a long scan with **Stop Scan**.
4. When results are ready, choose a match group in the sidebar to compare photos.

Hidden files and folders are skipped. A folder named **Arsiv Canavari Review** is excluded from scanning.

## Match types and formats

- **Exact duplicates:** Files with the same size are checked with SHA-256. Identical contents are grouped even when names or folders differ.
- **Similar frames:** Small previews are converted into visual fingerprints. Resized, re-saved, or slightly changed images may appear here. Review both the images and paths before moving or trashing anything.

The app scans common formats such as JPEG, PNG, HEIC/HEIF, TIFF, GIF, PSD, WebP, and AVIF, plus RAW extensions including ARW, CR2/CR3, DNG, NEF, RAF, and RW2. Whether a file can be compared depends on macOS being able to create a preview for it. Files without a preview are omitted from results.

## Similarity threshold and settings

The **Similarity Tolerance** control affects only visually similar matches. Its range is 2–6: lower values are stricter; higher values return more candidates and may include unrelated matches. The default is 6. After changing it, select **Rescan**. Exact-duplicate results are unaffected.

**Settings** lets you change the threshold, interface language, and whether RAW and PSD files are protected from bulk selection. The interface follows the macOS language by default; Turkish and English are available. RAW/PSD protection is enabled by default. Even with protection off, the app warns before sending those files to Trash.

You can sort match groups and files by modification date, newest first or oldest first, and by size, largest first or smallest first.

## Selecting and handling files

Open a group and select the files you want to remove. At least one file in each group must remain.

The **Select Matches** menu can select duplicates across groups or select by a scanned extension. When a group contains only one file of the chosen extension, that file stays selected as the group’s keeper. **Clear Selection** removes all selections.

- **Move to Review:** Selected files go into an **Arsiv Canavari Review** folder inside a destination you choose. Name collisions are renamed. This does not permanently delete files.
- **Trash:** The app asks for confirmation and moves files to the macOS Trash, where they can be restored.

Actions update the current results without starting another scan. If files change outside the app, select **Rescan** to refresh. The active library paths appear under the main heading. Right-click a preview to choose **Show in Folder** or **View**.

Before moving a selected file or sending it to the Trash, the app checks that it is still the same regular file from the scan. Changed, replaced, or symbolic-link files are skipped and should be rescanned.

## Scan history and privacy

The sidebar keeps the last 30 completed scans. A history entry shows the date, group counts, and folder paths; selecting one scans those folders again. Previous match results and previews are not saved. **Clear History** removes history from this Mac. Cancelled and failed scans are not added.

Photos are analyzed locally using small previews. The app does not scan Apple Photos or Lightroom catalogs directly; select the photo folders visible in Finder. Scan history is stored as a local JSON file in Application Support. A separate local fingerprint cache can speed up repeat scans by retaining file identity, size, modification time, visual fingerprints, and exact-match hashes when needed. The cache does not store image data or previews.

## Troubleshooting

- **No results:** Check that the selected folder contains supported image files and that the app can access it.
- **A RAW file is missing:** macOS may not have produced a preview. Export it to a supported image format and scan again.
- **Too many similar frames:** Set the threshold to **Strict** and rescan.
- **Results are out of date:** Rescan after another app changes the folders.

---

# Arşiv Canavarı Yardım

**Sürüm:** 1.1 · **Yıl:** 2026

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

Seçilen dosya taşınmadan veya Çöp Sepeti'ne gönderilmeden önce taramadaki dosyayla aynı ve normal bir dosya olduğu yeniden kontrol edilir. Değişmiş, değiştirilmiş veya sembolik bağlantıya dönüşmüş dosyalar atlanır; kütüphaneyi yeniden tara.

Üst başlık altında aktif kütüphaneyi oluşturan tarama klasörlerinin tam yolları görünür. Bir fotoğraf önizlemesine sağ tıklayarak **Klasörde Göster** ile Finder'da konumunu açabilir veya **Görüntüle** ile dosyayı varsayılan görüntüleyicide açabilirsin.

## Gizlilik ve kapsam

Fotoğraflar yerel olarak incelenir; uygulama görsel analizi için küçük önizlemeler kullanır. Apple Photos veya Lightroom kataloglarını doğrudan taramaz; bu uygulamalardaki fotoğraflara erişmek için Finder'da bulunan dosya klasörlerini seç.

Tarama geçmişi klasör yollarını macOS Application Support alanında yerel JSON dosyası olarak tutar. Tekrar taramaları hızlandırabilen ayrı bir yerel parmak izi önbelleği; dosya kimliğini, boyutunu, değiştirilme zamanını, görsel parmak izini ve gerektiğinde birebir eşleşme karmasını saklar. Görsel verisi veya önizleme saklamaz.

## Sorun giderme

- **Hiç sonuç çıkmadı:** Seçtiğin klasörün fotoğraf dosyalarını içerdiğini ve uygulamanın klasöre erişebildiğini kontrol et.
- **Bir RAW dosyası görünmüyor:** macOS o dosya için önizleme üretememiş olabilir. Dosyayı desteklenen bir görüntü biçimine dışa aktarıp taramayı yeniden deneyebilirsin.
- **Benzer kare listesi fazla geniş:** Benzerlik eşiğini **Sıkı** konumuna alıp yeniden tara.
- **Sonuçlar değişti:** Klasörlerdeki dosyaları başka bir uygulama değiştirdiyse yeniden tarama, güncel listeyi oluşturur.
