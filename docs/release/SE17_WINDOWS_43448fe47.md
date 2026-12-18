# Street Empire SE17 • Windows x64 deneme sürümü
16 Aralık 2026 • codex/se17-delivery • 43448fe47c7a45bfbb18f93fce91eb8775e728d3
ZIP dosyasını çıkarın. StreetEmpire.exe ile StreetEmpire.pck aynı klasörde kalmalı. Kaynak değişiklikleri commits.txt içinde. Main ve RC değişmedi. Yükleme yapılmadı.

## Takip ve paket
- Barikat yerleştirilirken yaklaşma şeridindeki yavaş araç da hesaba katılıyor. Aynı üç Vantaro takibinde takılma 6 → 1, sıçrama 3 → 0, sıfırlama 3 → 1. Trafik teması 45 → 55 arttı. İki deneme yine yakalanmayla bitti. Ayrıntılar spinBase18 ve spin18B içinde.
- 1.702/1.702 regresyon, 35/35 ek kontrol, 37/37 hedefli kontrol. Test kümeleri kesişiyor. Temiz ZIP açılışı 600 kare geçti.
- Paketli EXE eski test kaydını açtı. Ortaköy Liman takibinde yakalanınca 0 ödül, sonuç ekranında polis ve barikat görünür kaldı. Tekrar başlangıç çizgisine döndü. Normal kapatma ve yeniden açma sonrası garajda Kagero, ₺9.260, 20 itibar ve 2 yıldız. Windows ses çıkışı bulunamadı.
- Kagero 0,97 ile Ortaköy gece ikinci ve Galata birinci, ayrı profilde Liman üçüncü. Liman'da bir takılma. Üçünde de sıçrama, sıfırlama ve betik hatası sıfır. İkili testte önceki kapanış uyarıları tekrarlanmadı.

## Görsel ve performans
- Bogaz.mp4 bu revizyonda Godot MovieWriter, 30 FPS otomatik sürüş, 24 sn, ortalama −16,9 dB, tepe −1,6 dB. Once, Sonra ve EndBody önceki görsel çalışmanın karşılaştırması, son barikat değişikliğini göstermiyor. Sağ arka yansıma, vitrin tekrarları ve referans kalitesi açık.
- fixGPU.json görünür RTX 5060 Ti 1080p High Mobile. Arka planda headless kariyer testi vardı. 5.340 kare / 96,6 sn, yükleme dahil 55,3 FPS. 4.108 yarış karesi p50/p95/p99 16,67 / 17,35 / 17,64 ms. Geri sayım p99 166,84 ms. İlk dakika statik 278,11 MB, video 683,64 MB. İkinci yarış ölçüm süresi dolunca kesildi.
- Önceki sürümde deliverySim 8 turda 0 sahipsiz düğüm, statik 144,17 → 145,91 MB. Son paketin takip ve tekrar sonrası kapanışında 7 ObjectDB ve 7 Texture RID uyarısı. Garaj çıkışında yalnız 7 Texture RID. probe klasöründe oyun kodu olmadan Godot 4.7.2 Mobile ile -- Box temiz, -- Probe aynı 7 Texture RID uyarısını veriyor. ObjectDB kaynağı henüz doğrulanmadı. Fiziksel iPhone ve Xcode NOT RUN.

## Kariyer ve açık riskler

101 koşu, 85/85 oynandı, 84/85 geçildi. 12 Barselona etkinliği yalnız geliştirme derlemesinde. Kilitli etkinlik ve betik hatası yok. pursuit_wharf_survive kariyer Vantaro ile yakalanma, ayrı temiz Kagero koşusunda başarı. Önceki 5abc8ac92 koşusuna göre 20 → 19 takılma, 4 → 4 sıçrama, 9 → 5 sıfırlama. Bunların içindeki doğrudan oyuncu sıfırlaması 0 → 2. Bu iki koşu sebep kanıtı sağlamıyor. Yayın onayı verilmedi.

- pursuit_harbour_chase Vantaro 79,1 sn ve pursuit_wharf_escape Vantaro 67,6 sn oyuncu sıfırlamaları.
- taksim_circuit Kagero 47,8 sn ve Windmere 108,0 sn sıçramaları.
- Sonraki kontrol aynı kariyer durumunda bu iki oyuncu sıfırlamasının öncesindeki temasları izlemek. Test eşikleri korunmalı.

Yerel teslim klasörü build/SE17/Teslim-43448fe47. ZIP ve ham günlükler Git dışında. StreetEmpire-SE17-43448fe47-Win64.zip SHA-256 03F19BCB7581C5D73E1B72EDAFE2781AFF21F6E1F791EB0E34BE3790DE6C9A4C
