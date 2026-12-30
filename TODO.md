# Archive Canavari — TODO

## Performance

- [x] Add per-phase scan timing for folder enumeration, preview work, SHA-256 work, total processing time, and cache hits. Record files and worker count in the local scan log.
- [x] For RAW and PSD files, try an embedded thumbnail first and fall back to decoding the source image when no usable preview exists.
- [x] Limit external-volume scans to two workers; keep the existing maximum of four for local volumes.
- [x] Add a local fingerprint cache keyed by path, file identity, volume identity, size, and modification time. This targets repeat scans, not the first scan.
- [x] For duplicate candidates up to 16 MiB, read file data once and reuse it for both the visual fingerprint and SHA-256 digest.
- [x] Compile the current app build.
- [ ] Benchmark on both a mechanical external drive and an external SSD. Confirm thumbnail quality and whether the two-worker limit helps each device.

## Interface requests

- [x] Show exact duplicates by default, falling back to visually similar results if no exact groups were found.
- [x] Move bulk selection and file action controls from the bottom bar to the sidebar; make exact duplicate selection the first/default choice.
- [x] Report moved bytes after a move and bytes pending space recovery after moving files to Trash.
- [x] Use the app icon in place of the paw glyphs.

## Security test coverage

- [x] Skip image symlinks that point outside the selected library.
- [x] Recheck file identity before move/Trash; skip changed files and parent-path replacements.
- [x] Verify recovery from corrupt fingerprint-cache data and refresh after a changed file.
- [x] Install ClamAV/YARA, initialize ClamAV signatures, and add a reproducible EICAR positive plus benign negative smoke test (`scripts/security-smoke.sh`).

## Türkçe

### Performans

- [x] Klasör listeleme, önizleme, SHA-256, toplam işlem süresi ve önbellek isabetleri için aşama sürelerini ekle. Yerel tarama günlüğüne dosya ve işçi sayısını yaz.
- [x] RAW ve PSD dosyalarında önce gömülü küçük önizlemeyi kullan; uygun önizleme yoksa kaynak görüntüden üret.
- [x] Harici diskleri en fazla iki işçiyle tara; yerel disklerdeki mevcut dört işçi sınırını koru.
- [x] Yol, dosya kimliği, disk kimliği, boyut ve değiştirilme zamanına göre yerel parmak izi önbelleği ekle. Bu ilk taramayı değil, tekrar taramaları hızlandırmayı hedefler.
- [x] 16 MiB'a kadar birebir eşleşme adayı dosyaları bir kez okuyup hem görsel parmak izi hem SHA-256 hesabında aynı veriyi kullan.
- [x] Güncel uygulama sürümünü derle.
- [ ] Mekanik harici disk ve harici SSD’de süre ölç. Önizleme kalitesini ve iki işçi sınırının her disk türüne faydasını doğrula.

### Arayüz istekleri

- [x] Birebir kopyaları varsayılan göster; birebir grup yoksa benzer kareleri göster.
- [x] Toplu seçim ve dosya işlem düğmelerini alt çubuktan sol panele taşı; varsayılan seçim seçeneği birebir kopyalar olsun.
- [x] Taşıma sonrası taşınan boyutu, Çöp Sepeti işleminden sonra da Çöp Sepeti boşaltılınca açılacak alanı göster.
- [x] Pati simgeleri yerine program ikonunu kullan.

### Güvenlik test kapsamı

- [x] Seçili kütüphane dışına giden görsel sembolik bağlantılarını atla.
- [x] Taşıma/Çöp Sepeti öncesi dosya kimliğini tekrar doğrula; değişmiş dosya ve üst klasör bağlantısı değişimlerini atla.
- [x] Bozuk parmak izi önbelleğinden toparlanmayı ve değişen dosya sonrası önbelleğin yenilenmesini doğrula.
- [x] ClamAV imza veritabanını kur ve güncelle; EICAR pozitif ve temiz dosya negatif YARA/ClamAV duman testlerini `scripts/security-smoke.sh` ile çalıştır.
