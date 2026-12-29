# App Store listing for 1.3.1 (draft, 2026-12-29, checked against main 99318bf5, the code of release/ios-1.3.1)

What this build has, read from the code: 15 roads (seven in Istanbul, Izmir, Ankara, Tokyo, Osaka, Kyoto, Naples, Rome and Como), 14 cars, 115 career races over six seasons, 20 achievements, daily race, Weekly Trial, quick race, free drive, online through Game Center, six languages (Turkish, English, Italian, German, French, Spanish), optional one-time purchases. A measurement log exists but sends nothing (`COLLECT` is empty in `src/measure.ts`). Replace the whole 1.2.0 text: its "no purchases" lines are wrong now. Check the character counts in App Store Connect. Only Turkish and English are drafted here.

## Turkish (tr)

### Promotional text (under 170)
```text
İstanbul'dan Tokyo'ya 15 yol, 14 araba ve 115 yarışlık kariyer. Gece, yağmur, polis kovalamacası, haftanın turu ve online yarış.
```

### Description
```text
Street Empire, gerçek şehirlerden ilham alan yollarda geçen bir arcade sokak yarışı. Çoğunlukla gece, sık sık yağmurda.

YOLLAR
On beş yol: İstanbul'da yedi semt (Boğaz Sahili, Beyoğlu, Nişantaşı, Galata, Bağdat Caddesi, Yıldırım Mahallesi, Balat), İzmir ve Ankara, sonra Tokyo, Osaka, Kyoto, Napoli, Roma ve Como. Yarışlar gece, gün batımında, gündüz ve yağmurda yapılır.

KARİYER
Altı sezonda 115 yarış. Tur yarışı, eleme, patronla düello, zamana karşı, drift ve polis kovalamacası.

HER GÜN, HER HAFTA
Yedi günlük serisi olan günün yarışı ve her pazartesi yenilenen haftanın turu: bronz, gümüş ve altın süreler, haftalık sıralama. Ayrıca hızlı yarış, süresiz serbest sürüş ve 20 başarım.

SÜRÜŞ
Araç kendi hızlanır. Sen yön verir, fren yapar ve nitroyu ateşlersin. Virajda frene kısa dokunursan drift başlar, drift de nitroyu doldurur.

GARAJ
Bu oyun için tasarlanmış on dört araç. Motor, lastik, fren ve aerodinamiği yükselt. Rengi, boya tipini, jantı, kanadı, şeridi, cam filmini ve plakayı değiştir.

ONLINE
Game Center üzerinden 2 ile 4 kişi yarış ya da arkadaşını davet et. Online yarışta herkesin hız değerleri aynıdır. Her yoldaki en iyi süreler dünya ve arkadaş sıralamasına yazılır.

BİLMEN İYİ OLUR
- Kariyer, günlük ve haftalık yarışlar, hızlı yarış ve serbest sürüş internetsiz çalışır
- Reklam yok. İsteğe bağlı tek seferlik paketler araba ve boya açar; paketlerdeki her araba yarışarak da kazanılır. Oyun parası ve yükseltmeler satılmaz
- Telefon ısınırsa Ayarlar'da Pil tasarrufu var
- Hesap açman gerekmez. Game Center yalnızca online yarış ve sıralama için kullanılır
- Türkçe, İngilizce, İtalyanca, Almanca, Fransızca ve İspanyolca
```

### What's new
```text
- On iki yeni yol: Galata, Bağdat Caddesi, Yıldırım, Balat, İzmir, Ankara, Tokyo, Osaka, Kyoto, Napoli, Roma ve Como
- Dört yeni sezon, toplam 115 yarış
- Yeni arabalar, kaporta hasarı ve garajda daha fazla seçenek
- Haftanın turu: her pazartesi yeni yol, haftalık sıralama
- Serbest sürüş
- Mağaza: isteğe bağlı araba ve boya paketleri, satın alımları geri yükleme
- Ayarlar'da Pil tasarrufu, gizlilik ve destek bağlantıları
- Altı dil
```

## English (en-US)

### Promotional text (under 170)
```text
15 roads from Istanbul to Tokyo, 14 cars and a 115 race career. Night, rain, police chases, a weekly trial and online racing.
```

### Description
```text
Street Empire is an arcade street racing game on roads inspired by real cities, mostly at night, often in the rain.

THE ROADS
Fifteen roads: seven quarters of Istanbul (Bosphorus Shore, Beyoglu, Nisantasi, Galata, Bagdat Avenue, Yildirim Quarter, Balat), Izmir and Ankara, then Tokyo, Osaka, Kyoto, Naples, Rome and Como. Races run at night, at sunset, by day and in the rain.

THE CAREER
115 races over six seasons. Circuit, knockout, duels with bosses, time trial, drift and police chases.

EVERY DAY, EVERY WEEK
A daily race with a seven day streak, and a weekly trial that changes every Monday: bronze, silver and gold times and a weekly ranking. Also a quick race, free drive with no clock and 20 achievements.

DRIVING
The car accelerates by itself. You steer, brake and fire the nitro. Tap the brake into a bend to drift, and drifting fills the nitro.

THE GARAGE
Fourteen cars designed for this game. Upgrade engine, tyres, brakes and aero. Change paint, finish, rims, wing, stripes, glass tint and number plate.

ONLINE
Race 2 to 4 players through Game Center, or invite a friend. Everyone drives with the same speed figures online. Best times on each road go to the world and friends ranking.

GOOD TO KNOW
- Career, daily and weekly races, quick race and free drive work without internet
- No adverts. Optional one-time packs unlock cars and paints; every car in a pack can also be won by racing. Game money and upgrades are never sold
- If the phone gets warm, Settings has a Battery saver
- No account to create. Game Center is used only for online racing and ranking
- Turkish, English, Italian, German, French and Spanish
```

### What's new
```text
- Twelve new roads: Galata, Bagdat Avenue, Yildirim, Balat, Izmir, Ankara, Tokyo, Osaka, Kyoto, Naples, Rome and Como
- Four new seasons, 115 races in all
- New cars, body damage and more choice in the garage
- Weekly trial: a new road every Monday and a weekly ranking
- Free drive
- Shop: optional car and paint packs, and restore purchases
- Battery saver, privacy and support links in Settings
- Six languages
```

## Review notes: change for 1.3.0

Replace the last line of the 1.2.0 notes ("No purchases, no adverts, no tracking.") with:
```text
The police chase is arcade style: no people are hurt and there are no weapons. Optional one-time in-app purchases (cars and paint colours) through StoreKit; "Restore purchases" is in the shop. Every car in a pack can also be won by racing. No adverts, no tracking, no data collected.
```
Add to "HOW TO REACH EVERY MODE": "Weekly trial: main menu, Weekly Trial" and "Shop: main menu, Garage, then the shop button".

## App privacy answers for 1.3.0

Same as 1.2.0: **Data Not Collected, Tracking: No.** Purchases go through Apple; the game keeps the list of owned packs on the device. The measurement log stays on the device because `COLLECT` is empty; once it is switched on, see `docs/privacy-1.3.0-draft.md`.

## Owner, in App Store Connect, before a submission

- Non-consumables `rainy_night_pack` and `supporter_pack`, and the five older packs checked.
- Leaderboards `se.best.<road>` for every road in `ios/GameCenter.swift` (15) and the recurring weekly board `se.weekly` (start Monday 00:00 UTC, 7 days).
- Publish `docs/pages/privacy.html` (now with a 1.3.0 section) to the `pages` branch.

---

# Notes from earlier in 1.3.0: how it earns

## New for the player (text for "What's New")
**TR:** İki yeni semt: ışıklı kulesiyle Galata ve uzun, hızlı Bağdat Caddesi. 20 yarışlık İki Yaka Kupası. Serbest sürüş: süre ve rakip yok, kaydıkça kazan. Yeni açılış ekranı. Telefon daha az yorulur.
**EN:** Two new quarters: Galata with its lit tower, and the long, fast Bagdat Avenue. The Two Shores Cup with 20 races. Free drive: no clock, no rivals, earn as you slide. A new opening screen. Less work for your phone.

## How it earns
One-time purchases through Apple, no adverts, no random boxes, no paid advantage: every car in a pack can also be earned by racing, paints are looks only.

| Product (after `com.berkdemirok.midnightsyndicate.`) | Holds |
|---|---|
| `starter_pack` | Kagero, 2 paints |
| `premium_car_collection` | Halcyon, Falke RS |
| `legendary_collection` | Vantaro, 3 paints |
| `exclusive_paint_pack` | 8 paints |
| `vip_collection` | 4 paints |

- These are the product IDs of 1.1.0, so earlier buyers get the matching cars and paints back at the first start. That answers the open worry in `STORE_1.2.0.md` about lost purchases (guideline 3.1.1).
- Prices are only in App Store Connect; the game shows what Apple answers. A product that is not available there is not listed, and with none the shop button stays hidden.
- Code: `src/iap.ts` (rules, tested), `src/screens/shop.ts` (dialog), `ios/Store.swift` (StoreKit 2). Review the layout with `?auto&menu&shop`: the buttons then say ÖRNEK.
- Adverts were left out: they need an advertising SDK, an agreement and a tracking notice, and they add heat.

## The owner has to do, in App Store Connect
1. Check that the Paid Apps agreement, tax and bank details are active.
2. Look at the five in-app purchases: status, names, descriptions (their contents changed, see the table) and price; correct them and submit them with 1.3.0.
3. Create the leaderboards `se.best.galata`, `se.best.bagdat`, `se.best.yildirim` and `se.best.balat` (elapsed time to 1/100 s, lower is better) like the other three. Until then their ranking says it cannot be reached.
4. The store text of 1.2.0 says "no purchases" in both languages: change that line, and the review note.
5. Try one purchase and "Restore purchases" with a Sandbox account in TestFlight.

## Not verified
Any real or Sandbox purchase, and an iPhone run. Build 112 in the iPhone simulator showed the shop button, which needs a price from Apple for at least one product; how many of the five answered was not looked at.
