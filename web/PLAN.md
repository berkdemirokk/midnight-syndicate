# Three.js oyunu: gerçekçilik planı

Hedef: garaj, araba, sokak, ses ve sürüş birlikte gerçek ve bitmiş görünsün; iPhone 16'da 60 kare/sn çalışsın.
Görsel hedef: `docs/art/OWNER_TARGET_GARAGE_2026-12-12.png` (codex/se-recovery-20), araba çizimleri ve `REALISM_BRIEF_2026-12-07.md`.

## Aşama 1: üç araba, tek kusursuz yarış
| İş | Sorumlu | Yöntem | Sahip olduğu dosyalar | Bitti sayılması için |
|---|---|---|---|---|
| Aerovane Aurelion | racing-game-art-director | img2threejs | `src/car/aurelion.ts` | Beş açıda çizimle yan yana benziyor; hero ≤ 210k, race ≤ 90k, far ≤ 32k üçgen |
| Aerovane Lumessa | racing-game-art-director | img2threejs | `src/car/lumessa.ts` | Aynı |
| Garaj ve menü | racing-game-art-director | sahibin garaj görseli | `src/garage.ts`, `src/garage/`, `index.html` garaj bölümü | Hedef görselle yan yana aynı dünya; araba seçimi; telefon dik ve yatay |
| Sokak ve telefon hızı | racing-game-art-director | gerçekçilik notları | `src/race/world.ts`, `src/race/world/` | Telefon kademesinde kare ≤ 450k üçgen, ≤ 250 çizim, ayna dahil |
| Sürüş ve rakipler | vehicle-physics-engineer | ölçümle ayar | `src/race/sim.ts`, `tests/` | Drift, ağırlık, slipstream; ölçümler ve testler |
| Ses | automotive-audio-engineer | kayıtla kanıt | `src/audio.ts`, `src/audio/`, `public/audio/` | Üç ayrı motor, vites, rakip geçişi; dalga ölçümü |
| Yarış hissi | gameplay-experience-engineer | sürüşten sonra | `src/race/view.ts`, `src/race/fx.ts`, `src/race/hud.ts` | Kamera, duman, nitro, hız hissi, başlangıç ve bitiş |
| Bağımsız kontrol | independent-game-qa | hiçbirini yazmadı | yok | Her işi geri çevirebilir |
| Birleştirme, son karar | stüdyo yönetimi | | `src/main.ts`, `src/ctx.ts`, `src/car/fleet.ts`, `design.ts` | Hepsi birlikte test edilir, sonra oynanabilir bağlantı güncellenir |

## Aşama 2: içerik
Kalan arabalar (her biri için önce özgün tasarım çizimi), Istanbul'un diğer semtleri, gündüz ve gün batımı, kariyer, para, modifiye, kayıt.

## Aşama 3: iPhone
iOS paketi, gerçek iPhone ölçümü, TestFlight, App Store. Yükleme ve mağaza adımları sahibin onayıyla yapılır.

## Değişmeyen kurallar
Gerçek marka ve logo yok. Ücretli servis yok. Görüntüsüne bakılmamış iş bitti sayılmaz. Telefonda ölçülmemiş hız "iyi" diye yazılmaz.
