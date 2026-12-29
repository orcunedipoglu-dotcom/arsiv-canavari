# Archive Canavari — TODO

## Performance

- [ ] Measure external-volume scan time by phase: folder enumeration, preview generation, and SHA-256 hashing. Record files per second and compare before/after changes.
- [ ] For RAW and PSD files, try the embedded thumbnail first and fall back to decoding the source image when no usable preview exists. Check that visual matching remains reliable.
- [ ] Tune scan concurrency for external volumes. Benchmark two workers against the current maximum of four; keep internal SSD behavior unchanged unless measurements show a benefit.
- [ ] Add a local fingerprint cache for unchanged files, keyed by stable file identity, size, and modification time. Invalidate entries safely when files or volumes change. This targets repeat scans, not the first scan.

## Türkçe

### Performans

- [ ] Harici disk taramasında klasör listeleme, önizleme üretimi ve SHA-256 aşamalarının sürelerini ölç. Saniyedeki dosya sayısını kaydedip değişiklik öncesi/sonrasını karşılaştır.
- [ ] RAW ve PSD dosyalarında önce gömülü küçük önizlemeyi dene; kullanılabilir önizleme yoksa kaynak görüntüden üret. Görsel eşleşme kalitesini kontrol et.
- [ ] Harici diskler için eşzamanlı tarama sayısını ölçerek ayarla. Mevcut en fazla dört işçiyi iki işçiyle karşılaştır; ölçüm fayda göstermedikçe dahili SSD davranışını değiştirme.
- [ ] Değişmemiş dosyalar için yerel görsel parmak izi önbelleği ekle. Dosya kimliği, boyutu ve değiştirilme zamanını anahtar olarak kullan; dosya veya disk değişince kayıtları güvenli biçimde geçersiz kıl. Bu madde ilk taramayı değil, tekrar taramaları hızlandırmayı hedefler.
