# App Store listing draft (STREET EMPIRE) - TR and EN

> NOTE (2026-12-14): this file is superseded by docs/release/APP_STORE_METADATA.md (field notes) and docs/release/G2_APP_STORE_CONNECT_SHEET.md (fill-in sheet). The store text lives in docs/store/APP_STORE_METADATA.md. Do NOT paste anything from this file into App Store Connect. It is kept as history only; the three statements about police chases, the age rating basis and screenshot sizes below were corrected in place.

> SUPERSEDED (2026-11-29): the store text now lives in docs/store/APP_STORE_METADATA.md (EN and TR). This older
> vertical-slice draft (three cars, one track, "LATER" features) is kept as history only. Do not copy text from it.

Status: DRAFT. Owner approves every line. Nothing here is published.
Milestone tags: **VS** = vertical slice (one track, three cars, AI rivals, nitro, drift; ARCHITECTURE.md and
replica/recon.md). **LATER** = after the vertical slice. The repo does not define further milestone names [E].
Every feature line below is NOT BUILT YET. Do not publish a feature claim before its milestone ships.
Character limits (subtitle, promotional text, description, keywords) are general App Store knowledge and are
UNVERIFIED. Check them in App Store Connect before submitting.
Trademark and name availability: web check only (docs/brand/NAME_CHECK.md, 2026-11-28); real TÜRKPATENT/EUIPO/USPTO search NOT DONE (unverified).

## 1. App name options

| Option | Notes |
|---|---|
| Street Empire | current project name (project.godot config/name); high risk as an exact store name: "Street Empire Life Simulator" is already on the App Store, see docs/brand/NAME_CHECK.md |
| Street Empire: Istanbul Racing | adds a descriptor (NAME_CHECK.md recommendation); check length and trademark |
| Street Empire Racing | alternative (NAME_CHECK.md); check trademark |

## 2. Subtitle

- EN: Neon night street racing
- TR: Neon gece sokak yarışı

## 3. Promotional text

- EN: Rain, neon and a rival in your mirror. Race the city after midnight.
- TR: Yağmur, neon ve dikiz aynanda bir rakip. Gece yarısından sonra şehirde yarış.

## 4. Description

### English

Street Empire is an arcade racer set in a rain-soaked city after dark. Take the wheel, read the wet
asphalt, and push your car through corners with drift and nitro.

Features (each line is tagged with its milestone; none is built yet):
- Arcade driving with drift and a nitro boost that drains and refills. [VS]
- A closed city circuit with checkpoints, laps and a live race position. [VS]
- Three cars with different handling, shown in the garage. [VS]
- Rival drivers who race the line and overtake you. [VS]
- Night lighting with neon, wet road reflections and rain. [VS, look depends on device tests]
- Police pursuit with cars that chase you through the city. [LATER]
- Career progression across several stages. [LATER]

The game works offline. It needs no account and collects no personal data. [VS: offline is a design rule;
verify before publishing]

### Turkish

Street Empire, yağmurlu ve neon ışıklı bir şehirde geçen bir arcade yarış oyunu. Direksiyona geç, ıslak
asfaltı oku ve arabanı drift ve nitro ile virajlardan geçir.

Özellikler (her satır kendi milestone'unu gösterir; hiçbiri henüz yapılmadı):
- Drift ve azalıp dolan nitro ile arcade sürüş. [VS]
- Kontrol noktalı, tur sayan ve canlı sıra gösteren kapalı şehir pisti. [VS]
- Garajda gösterilen, farklı sürüş özelliklerine sahip üç araba. [VS]
- Çizgiyi takip eden ve seni geçen rakip sürücüler. [VS]
- Neon, ıslak yol yansımaları ve yağmurlu gece aydınlatması. [VS, cihaz testine bağlı]
- Seni şehirde kovalayan polis arabaları. [LATER]
- Birkaç aşamalı kariyer ilerlemesi. [LATER]

Oyun çevrimdışı çalışır. Hesap gerektirmez ve kişisel veri toplamaz. [VS: çevrimdışı tasarım kuralıdır;
yayınlamadan önce doğrulanmalı]

## 5. Keywords (EN, comma-separated, UNVERIFIED limit)

racing, arcade, drift, night, neon, city, car, offline, cars, speed

## 6. Anahtar kelimeler (TR)

yarış, arcade, drift, gece, neon, şehir, araba, çevrimdışı, hız

## 7. What's new (first release, EN and TR)

- EN: First version. Vertical slice: one city track, three cars, rival drivers, drift and nitro.
- TR: İlk sürüm. Dikey dilim: bir şehir pisti, üç araba, rakip sürücüler, drift ve nitro.

Each line describes only VS features. Update this when a milestone ships.

## 8. Wording rules for this listing

- No claims of "best", "number one", "top" or any ranking. No competitor or real-world brand names.
- No feature claim without its milestone tag. Remove a feature line if its milestone slips.
- Original wording only. Do not copy text from another game's store page.

## 9. Age rating self-assessment (DRAFT, owner must answer the questionnaire)

Owner must answer the questionnaire in App Store Connect. Apple's 2025 overhaul added 13+, 16+ and 18+ [S].
The questionnaire deadline (2026-01-31) has passed [S]. Owner answers for the current app.

Draft reasoning, corrected 2026-12-14 against the built game where marked (docs/store/AGE_RATING.md is the current answer set):
- Genre: racing. Cars, speed, drift. No real-world brands in the vertical slice [ARCHITECTURE.md; verify in art].
- Crime theme: police chases ARE in 1.0 as a basic mode (police cars chase the player, the player escapes or is busted; game/race/pursuit/). No weapons, no injury shown [checked in the build, see docs/store/AGE_RATING.md].
- Violence: crashes may show. Depth of crash visuals is not decided [unverified]. Owner decides the level.
- Gambling: none planned for VS. Any paid random item would need odds disclosure (3.1.1) and changes this answer.
- Mature content: none in the design docs. No user-generated content, no chat, no web links [ARCHITECTURE.md].
- Draft band: likely 9+ or 12+ equivalent by content, not 16+ or 18+. Owner must confirm after answering.
  This is a guess. The tier mapping is not in the research file [unverified].

Owner must answer: the violence intensity, the crash presentation, any chase depth, any paid random item,
and whether the store page or in-app text has any mature wording.

## 10. Screenshots and previews (store listing, owner approves)

Sizes: the game is landscape only, so iPhone screenshots are landscape: 2868 x 1320 (6.9-inch) or 2556 x 1179, 1 to 10 images,
no alpha (docs/release/G3_STORE_SCREENSHOT_SHOTLIST.md). iPad 13-inch 2064 x 2752 or 2048 x 2732 if the app runs on iPad [S]. Screenshots must come from the
capture harness or a real device. Desktop numbers are not iPhone numbers (ARCHITECTURE.md).
