# STREET EMPIRE: iPhone test sayfası (sahip için, 2026-12-08)

Amaç: telefonda ilk gerçek ölçümü almak. Bu sayfadaki fotoğraflar ve notlar, puan tablosundaki en büyük açığı (4 puan)
kapatır. Toplam süre yaklaşık 40 dakika.

Bu sayfa yalnızca bir yöntemdir. Henüz hiçbir iPhone sonucu yok. Bilgisayarda alınan sayılar iPhone sayısı değildir.

## 0. Gerekenler

- iPhone (şarjı en az %80, kılıfsız), TestFlight uygulaması.
- Oyunun **performans kartlı test sürümü**. Bu sürüm `ios-perf-N` etiketiyle yapılır. Normal mağaza sürümünde
  (`ios-release-N`) kart yoktur. Yükleme senin onayınla yapılır; sürüm hazır olunca TestFlight sana bildirim gönderir.
- Fotoğraf için ikinci bir telefon ya da ekran görüntüsü (yan tuş + ses açma tuşu birlikte).

## 1. TestFlight'tan yükle (3 dakika)

1. TestFlight uygulamasını aç.
2. **Street Empire**'a dokun. Yapı numarası (build) en yüksek olanı seç.
3. **Yükle** (ya da **Güncelle**) düğmesine bas. Bitince **Aç**'a bas.
4. Yapı numarasını bir yere yaz. TestFlight'ta uygulama adının altında yazar (örnek: "1.0 (57)").
5. Ana menünün sağ alt köşesindeki sürüm satırının fotoğrafını çek. 2026-12-11 sonrası yapılarda orada commit de yazar
   (örnek: "v1.0  ·  83b7e978 production/visual-reconstruction run 41"). Performans kartının ilk satırı da aynı commit'i
   gösterir. Commit yazmıyorsa bu yapı 2026-12-11'den eskidir.

## 2. Ayarlar (2 dakika)

1. Ana menüde **AYARLAR**'a gir.
2. **GRAFİK > KALİTE**: **DÜŞÜK** seç. (Daha yeni sürümlerde aynı ayarın adı **GRAFİK MODU > PERFORMANS**.)
3. **PERFORMANS** bölümünde **PERFORMANS KARTINI GÖSTER** düğmesini aç.
   Bu satır yoksa yanlış sürüm yüklenmiştir (mağaza sürümü). Bana yaz.
4. Telefonda Düşük Güç Modu kapalı olsun. Şarj aletini çıkar. Telefon başlarken soğuk olsun.

## 3. Üç yarış, her biri 10 dakika, hepsi DÜŞÜK (PERFORMANS) ayarında

Her yarışı **ANA MENÜ > KARİYER > SERBEST YARIŞ** ile aç (OYNA düğmesi değil, o önerilen yarışı açar):

| Sıra | PİST | GÜN SAATİ | Süre |
|---|---|---|---|
| 1 | BOĞAZ | GECE | 10 dakika |
| 2 | TAKSİM | GECE | 10 dakika |
| 3 | NİŞANTAŞI | GECE | 10 dakika |

- YÖN: NORMAL. RAKİP: değiştirme (varsayılan 3).
- Bir yarış 10 dakikadan kısa biterse aynı pisti tekrar başlat. 10 dakika dolana kadar art arda oyna.
- Üç pist arasında mola verme. Telefon ısınması da ölçümün bir parçası.
- Test sürümünde bütün pistler açıktır (kariyerde ilerlemen gerekmez). Pist listesinde TAKSİM ya da NİŞANTAŞI yoksa
  yanlış sürüm yüklenmiştir. Listede ne gördüğünü yaz ve sıradakine geç.

## 4. Performans kartı: nasıl okunur, nasıl fotoğraflanır

Kart yarış sırasında ekranın üst ortasında, koyu bir kutu içinde 6 satır olarak görünür.
Yarış bitince başında **LAST RACE** yazan son hali sonuç ekranında ve menülerde kalır.

Her yarışta **2 fotoğraf** çek:

1. **Yarış sırasında**, 5. dakika civarında, düz bir yolda (oyunu durdurma, kart canlı kalsın).
2. **Yarış bitince**, sonuç ekranında **LAST RACE** kartı.

Fotoğrafta kartın 6 satırının hepsi okunur olsun. Yakından çek, parlama olmasın.

Kartta ne var (bilmen gerekmiyor, sadece fotoğraf yeterli):

- 1. satır: kalite (low), telefon modeli, iOS sürümü, kaç dakikadır oynandığı.
- 2. satır: kare süresi. `mean` ortalama, `p50` tipik kare, `p95` ve `p99` en yavaş karelerdir. `>20ms` takılan
  karelerin payıdır. `max after GO` start sonrası en uzun donmadır.
- 3. satır: son dakikanın ve ilk dakikanın kare hızı (fps). **Isı göstergesi = `drift`** (son dakika eksi ilk dakika
  fps). Gerçek ısı ölçümü değildir, dolaylı bir işarettir: eksiye giderse telefon ısınıp yavaşlıyor demektir.
  `thermal n/a` yazar, çünkü oyun motoru telefonun ısı durumunu okuyamaz. Bu yüzden ısıyı elinle de not et (bölüm 5).
- 4. satır: bellek (`mem`, `vram`, MB) ve iOS bellek uyarısı sayısı (`mem warnings`). 0 olmalı.
- 5. satır: çizim sayısı ve sonuç (`PASS`, `MISS ...` ya da `wait`). `wait` normaldir: tam sonuç için 20 dakikalık
  tek oturum gerekir.
- 6. satır: GPU süresi ve ışık haritası belleği.

## 5. Ne not edeceksin

Her pist için şu tabloyu doldur (kağıt ya da not uygulaması yeter):

| Soru | BOĞAZ | TAKSİM | NİŞANTAŞI |
|---|---|---|---|
| Telefon arkası ısısı (soğuk / ılık / sıcak / çok sıcak) | | | |
| Pil yüzdesi başta ve sonda | | | |
| Takılma oldu mu? Nerede, kaçıncı dakikada? | | | |
| Oyun kapandı ya da dondu mu? Ne yaparken? | | | |
| Ekran karardı / ses kesildi / dokunma tepki vermedi mi? | | | |
| Gözüne çirkin ya da bozuk gelen bir şey | | | |

Bir de genel olarak:

- Telefon modeli (örnek: iPhone 13), iOS sürümü, yapı numarası.
- Oyun kendiliğinden kapandıysa: tekrar açıldı mı, kayıt duruyor mu?
- Ayarlar > Gizlilik ve Güvenlik > Analiz ve Geliştirmeler > Analiz Verileri içinde "Street Empire" ile başlayan bir
  dosya varsa adını yaz. Bu bir çökme kaydıdır. Varsa, TestFlight'ın kendi geri bildirim ekranından da gönderebilirsin.

## 5b. Isınma testi: art arda 10 yarış (yaklaşık 30 dakika, ayrı bir gün olabilir)

Başka oyunlarda en iyi telefonlar bile birkaç yarıştan sonra çok ısınıyor. Bizim oyunda bu ne zaman oluyor, onu görmek
istiyoruz.

1. Telefon soğukken başla. Şarj aleti takılı olmasın, kılıf çıkarılmış olsun.
2. Ayarlara dokunma: DÜŞÜK (PERFORMANS) kalsın.
3. **KARİYER > SERBEST YARIŞ > BOĞAZ > GECE** yarışını 10 kez art arda oyna. Aralarda mola verme.
4. **1., 5. ve 10. yarışın sonunda** sonuç ekranındaki LAST RACE kartının fotoğrafını çek ve aşağıdaki satırı doldur.

| Yarış | Telefonun arkası (soğuk / ılık / sıcak / elde tutulmayacak kadar sıcak) | Karttaki `p50` (2. satır, ms) | Pil % |
|---|---|---|---|
| 1 | | | |
| 5 | | | |
| 10 | | | |

`p50` milisaniyedir. Saniyedeki kare sayısını (fps) biz hesaplarız (1000 / p50). Sen yalnızca sayıyı yaz.
Yarışların arasında iOS "iPhone'un soğuması gerekiyor" uyarısı çıkarsa ya da ekran kararırsa kaçıncı yarışta olduğunu yaz.

## 6. Bana ne göndereceksin

1. 6 fotoğraf (her pistte 2) ve ısınma testinden 3 fotoğraf.
2. Doldurduğun iki tablo.
3. Telefon modeli, iOS sürümü, yapı numarası.

Bu sonuçlar GRAPHICS_BENCHMARK.md dosyasına telefon adıyla yazılır. Bilgisayar sayılarıyla karıştırılmaz.
