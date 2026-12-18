# Street Empire 1.0 · 15 Aralık sürüm taslağı

Amaç, oyuncunun ilk yarıştan garaja ulaşması, aldığı içeriği kalıcı olarak kullanması ve satın alımlarını yeniden kurulumdan sonra geri alabilmesi. Başarı ölçüsü çalışan ve doğrulanmış akışlardır. Gelir veya Apple kabulü garanti edilemez.

## Seçenekler
Yerel paket cihaz dağıtımı sağlamaz. Sadece TestFlight dağıtımı cihaz testi sağlar. Kullanıcı, başarılı kontrollerden sonra TestFlight ve Apple incelemesini seçti. Uygulama ücretsiz, mevcut beş tek seferlik ürün korunur. Reklam, abonelik ve yeni ödeme sistemi eklenmez.

## Kapsam
- GitHub a41d2f710 tabanından ayrı dal. Soğuk açılışta menüden yarışa geçiş, kayıt kurtarma, sürüş, göstergeler ve güncel ödüller doğrulanır. Test sınırları korunur.
- Mağazada StoreKit fiyatı olmayan ürün satın alınamaz. Eksik ürünler yeniden istenebilir. Geri yükleme cevapsız kalırsa arayüz kilitlenmez. Satın alma kalıcı kaydedilmeden işlem kapatılmaz. İki Premium araca zaten sahip olanlara değersiz satın alma sunulmaz.
- Ürün metinleri Starter için Wildfire ve iki boya, Premium için Windmere ve Cassira, Legendary için Vantaro ve üç boya olarak eşleştirilir. Boya paketi sekiz renk, VIP rozet ve dört metalik renk verir. USD fiyat önerisi sırasıyla 1,99 / 4,99 / 9,99 / 0,99 / 2,99. Fiyatlar kullanıcı onayı ve Apple ekranı kontrolüyle girilir.
- Başarılı yerel test ve GitHub CI sonrası benzersiz sürüm etiketi ile StoreKit açık iOS arşivi yüklenir. Apple işleme sonucu ve sürüm numarası doğrulanır. Gerçek iPhone satın alma, iptal ve geri yükleme kanıtı, Apple tarafından istenen kayıt, ürün fiyatları, inceleme görüntüleri ve doğru açıklamalar kontrol edilir. Beş ürün ve doğru arşiv aynı incelemeye eklenir. Eksik kanıt gönderildi olarak işaretlenmez.
- Önceki sürüm ve kayıtlar korunur. Yükleme hatasında aynı etiketi taşımadan nedeni kaydedilir. Dağıtım için mevcut Apple yayın ayarı korunur.

Onay 15 Aralık 2026. Kullanıcı beş fiyatı onayladı ve yeni TestFlight sürümünden kaydı kendisinin sağlayacağını belirtti. Canlı App Store Connect ekranında manuel yayın seçili. Yedi cevap hem inceleme notlarına hem mesaja eklenecek. Gerçek sürüm ve cihaz bilgileri kayıttan alınacak. Bağımsız değerlendirme ile kalan kalite açıkları raporlanacak.
