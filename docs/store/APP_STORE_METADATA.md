# App Store metadata: Street Empire

Status: the English and Turkish texts are entered and saved in App Store Connect (app Street Empire Racing, version 1.0, 2026-12-14, on the owner's order of 21:22 TRT). The Spanish and Catalan texts are drafts and are not entered. Version 1.0 with build 54 was submitted to App Review on 2026-12-15, 00:26 TRT, on the owner's order; the release after approval is manual.
Character counts are Python len() of the exact text in each block (Unicode code points, so Turkish letters count as one).
Facts come from game/race/events.gd (the career ladder, the mode events and the pursuit events) and game/vehicles/car_catalog.gd (30 cars). Counts are written as "70+" and "30" on purpose, so the copy stays true when events or cars are added. Feature claims the owner has not play-tested are listed under Owner checks below.

Checked on 2026-12-14 against the code (only these parts were re-checked): 73 events in game/race/events.gd (the 12 Barcelona events of game/cities/barcelona/city.json are debug-only and are not counted or promised); 7 track scenes, all in Istanbul (the old city circuit is not used by any release event); the 8 player-visible place names (game/ui/i18n.gd, keys place.*; the career map shows 9 districts, the ninth is the championship district, so the copy gives no district count); 30 cars in game/vehicles/car_catalog.gd; interface languages Turkish, English, Spanish and Catalan (game/core/settings.gd LANGUAGES); landscape only (game/project.godot). The sentences on stars, rivals, the replay camera and the graphics presets were corrected against the code on the evening of 2026-12-14. The name "Arden Bay" was removed from everything a player sees on 2026-12-08 (owner decision) and must not appear in store text.

## Shared fields

- Bundle ID: com.berkdemirok.midnightsyndicate (matches the `iOS` preset in game/export_presets.cfg).
- Primary category: Games > Racing
- Secondary category: Games > Action
- Copyright: 2026 Berk Demirok (entered 2026-12-14)
- Support URL: https://berkdemirokk.github.io/midnight-syndicate/support.html (published 2026-12-01 from the `pages` branch)
- Marketing URL (optional): https://berkdemirokk.github.io/midnight-syndicate/ (entered for English and Turkish on 2026-12-15, 00:31 TRT, while the version waits for review)
- Product page header and search results image (optional): `header_3840x1646.png` and `search_2160x1440.png`, one frame of the game at sunset in Ortakoy, uploaded to the Asset Library on 2026-12-15, accepted there as "Product Page Header" and "Search Results", not submitted. Apple accepts them for a first version only in the same submission as that version; once 1.0 is approved they can be sent for review on their own from the Asset Library (Add for Review), without a new version. App preview video, App Clip, iMessage and Game Center are optional and not used.
- Privacy policy URL: https://berkdemirokk.github.io/midnight-syndicate/privacy.html (published 2026-12-01 from the `pages` branch)
- Price: Free. Availability: 173 countries and regions. China mainland and Vietnam are left out because games need a local licence there; this can be changed at any time. Not offered on Macs with Apple silicon. Release after approval: manual.
- Platform: iPhone only, landscape. iPad is not decided (see RELEASE_CHECKLIST.md step 27).
- In-app purchases: five one-time packs from the first build with the store on (owner, 2026-12-15): `docs/store/IN_APP_PURCHASES.md`. Version 1.0 (54) had none. The English and Turkish descriptions below, which name the purchases, were entered and saved in App Store Connect on 2026-12-15, 14:28 TRT (the version is rejected, so it can be edited; nothing was sent).

## English (en-US)

### App name (20 / 30 characters)

```text
Street Empire Racing
```

### Subtitle (27 / 30 characters)

```text
Offline night street racing
```

### Promotional text (153 / 170 characters)

```text
Race through rain and neon at night: 70+ events of street races, drift, elimination and police pursuit across Istanbul-inspired districts. Fully offline.
```

### Keywords (89 / 100 characters)

```text
street racing,arcade racer,drift,nitro,night,rain,garage,tuning,police chase,offline,cars
```

### Description (1864 / 4000 characters)

```text
Street Empire is an arcade street racing game set in a city that runs from daylight to rainy night. Climb an underground racing ladder through more than 70 events: circuit races, time trials, drift sessions, elimination runs, boss duels and police pursuits. Events run in daylight, at sunset and on rainy nights.

Races take place in fictional districts inspired by Istanbul: Ortaköy, the Bosphorus coast road with its suspension bridge, Maslak with its towers and viaduct, Galata, Yildirim, Dolapdere, Taksim and Nisantasi. Some events run the track in reverse, and some chapters end with a boss duel.

Races are short and easy to read. Drift to fill your nitro, then spend it on a burst of speed when the road opens up. The controls are touch based.

Circuit races put you against rival drivers in their own cars, with different skill levels. Some events add ambient traffic to the road.

Win races to earn cash and reputation. Cash buys cars and performance upgrades for the engine, tyres, nitro and weight. Paint and rim colours are free in the garage. Every career event ends on a results screen with stars: first place earns three, a podium finish two, and any finish at least one. Time trials and drift sessions give stars for beating set times or scores.

All 30 cars are fictional, from the street starter to a hypercar. The replay camera shows a finished race again with trackside, chase, bumper and orbit shots.

Also in the game:
- Touch controls, a pause menu with settings and restart
- Graphics presets: Performance, Balanced and Quality
- Interface in Turkish, English, Spanish and Catalan
- Progress saved on your device

The game is free to download and runs offline. Optional one-time purchases add cars or paint colours; every car can also be earned by racing. There are no ads, no accounts and no random rewards, and the game collects no data.
```

### What's new in 1.0 (251 characters, no fixed limit)

```text
First release. More than 70 events in Istanbul-inspired districts: races, time trials, drift, elimination and police pursuits. A garage with 30 cars, paint, rims and upgrades, a replay camera, and an interface in Turkish, English, Spanish and Catalan.
```

## Turkish (tr)

### Uygulama adı (20 / 30 characters)

```text
Street Empire Racing
```

### Alt başlık (28 / 30 characters)

```text
Çevrimdışı gece sokak yarışı
```

### Tanıtım metni (148 / 170 characters)

```text
Yağmurlu gecede neon altında yarış: İstanbul esintili bölgelerde drift, eleme ve polis kovalamacası dahil 70'ten fazla etkinlik. Tamamen çevrimdışı.
```

### Anahtar kelimeler (97 / 100 characters)

```text
sokak yarışı,yarış oyunu,drift,nitro,gece,yağmur,garaj,modifiye,polis,kovalamaca,çevrimdışı,araba
```

### Açıklama (2000 / 4000 characters)

```text
Street Empire, gündüzden yağmurlu geceye uzanan bir şehirde geçen arcade sokak yarışı oyunu. Yer altı yarış merdiveninde tırmanın: pist yarışları, zamana karşı yarışlar, drift oturumları, eleme turları, patron düellosu ve polis kovalamacalarından oluşan 70'ten fazla etkinlik. Etkinlikler gündüz, gün batımında ve yağmurlu gecelerde yapılır.

Yarışlar, İstanbul'dan esinlenilmiş kurgusal bölgelerde yapılır: Ortaköy, köprülü sahil yolu Boğaz, gökdelenleri ve viyadüğüyle Maslak, Galata, Yıldırım, Dolapdere, Taksim ve Nişantaşı. Bazı etkinlikler pisti ters yönde sürer; bazı bölümler patron düellosuyla biter.

Yarışlar kısa ve okunabilir. Drift yaparak nitro doldurun, yol açıldığında hız patlaması için kullanın. Kontroller dokunmatik ekran üzerinden çalışır.

Pist yarışlarında farklı beceri seviyelerinde, kendi arabalarıyla yarışan rakipler bulunur. Bazı etkinliklerde yoldaki trafik de sürüşe eşlik eder.

Yarışları kazanarak nakit ve itibar kazanın. Nakitle araba satın alır, motor, lastik, nitro ve ağırlık için performans yükseltmeleri yaparsınız. Garajda boya ve jant renkleri ücretsizdir. Her kariyer etkinliğinin sonunda yıldızların görüldüğü bir sonuç ekranı çıkar: birincilik üç, ilk üçe girmek iki, yarışı bitirmek en az bir yıldız getirir. Zamana karşı etkinliklerde ve drift oturumlarında yıldız, belirlenen süre ya da puanlarla kazanılır.

30 arabanın tamamı kurgusaldır; başlangıç arabasından bir hiperarabaya kadar uzanır. Tekrar kamerası, bitirdiğiniz yarışı pist kenarı, takip, tampon ve yörünge çekimleriyle yeniden gösterir.

Oyunda ayrıca:
- Dokunmatik kontroller; ayarlar ve yeniden başlatma seçenekli duraklatma menüsü
- Grafik ayarları: Performans, Dengeli ve Kalite
- Türkçe, İngilizce, İspanyolca ve Katalanca arayüz
- İlerlemenin cihazınızda kaydedilmesi

Oyun ücretsiz indirilir ve çevrimdışı çalışır. İsteğe bağlı, tek seferlik satın alımlar araba ya da boya rengi ekler; her araba yarışarak da kazanılır. Reklam, hesap ve rastgele ödül yoktur; hiçbir veri toplanmaz.
```

### Yenilikler (1.0) (241 characters, no fixed limit)

```text
İlk sürüm. İstanbul'dan esinlenen bölgelerde 70'ten fazla etkinlik: yarış, zamana karşı, drift, eleme ve polis kovalamacası. 30 araba, boya, jant ve yükseltmeler için garaj, tekrar kamerası, Türkçe, İngilizce, İspanyolca ve Katalanca arayüz.
```

## Spanish (es-ES)

### Nombre de la app (22 / 30 characters)

```text
Street Empire Carreras
```

### Subtítulo (26 / 30 characters)

```text
Carreras nocturnas offline
```

### Texto promocional (166 / 170 characters)

```text
Corre de noche entre lluvia y neón: más de 70 eventos de carreras, derrapes, eliminatorias y persecuciones policiales en barrios inspirados en Estambul. Sin conexión.
```

### Palabras clave (98 / 100 characters)

```text
arcade,derrape,nitro,noche,lluvia,garaje,tuning,persecución,policía,sin conexión,coches,conducción
```

### Descripción (2216 / 4000 characters)

```text
Street Empire es un juego arcade de carreras urbanas ambientado en una ciudad que va del día a la noche lluviosa. Sube por una escalera de carreras clandestinas a lo largo de más de 70 eventos: carreras en circuito, contrarrelojes, sesiones de derrape, eliminatorias, duelos contra jefes y persecuciones policiales. Los eventos se disputan de día, al atardecer y en noches de lluvia.

Las carreras se disputan en barrios ficticios inspirados en Estambul: Ortaköy, la carretera costera del Bósforo con su puente colgante, Maslak con sus torres y su viaducto, Galata, Yildirim, Dolapdere, Taksim y Nisantasi. Algunos eventos recorren el circuito en sentido inverso y algunos capítulos terminan con un duelo contra un jefe.

Las carreras son cortas y fáciles de leer. Derrapa para llenar el nitro y gástalo en una ráfaga de velocidad cuando la carretera se abra. Los controles son táctiles.

Las carreras en circuito te enfrentan a pilotos rivales con sus propios coches y distintos niveles de habilidad. Algunos eventos añaden tráfico ambiental a la carretera.

Gana carreras para conseguir dinero y reputación. El dinero compra coches y mejoras de rendimiento para el motor, los neumáticos, el nitro y el peso. Los colores de pintura y de llantas son gratis en el garaje. Cada evento de la carrera termina en una pantalla de resultados con estrellas: el primer puesto da tres, el podio dos y cualquier llegada a meta al menos una. Las contrarrelojes y las sesiones de derrape dan estrellas por batir tiempos o puntuaciones fijados.

Los 30 coches son ficticios, desde el coche básico de calle hasta un hiperdeportivo. La cámara de repetición muestra de nuevo una carrera terminada con planos a pie de pista, de persecución, de parachoques y en órbita.

Además, en el juego:
- Controles táctiles, un menú de pausa con ajustes y reinicio
- Ajustes gráficos: Rendimiento, Equilibrado y Calidad
- Interfaz en turco, inglés, español y catalán
- Progreso guardado en tu dispositivo

El juego se descarga gratis y funciona sin conexión. Las compras opcionales, de pago único, añaden coches o colores; todos los coches también se consiguen corriendo. No hay anuncios, cuentas ni premios al azar, y el juego no recopila datos.
```

### Novedades (1.0) (277 characters, no fixed limit)

```text
Primera versión. Más de 70 eventos en barrios inspirados en Estambul: carreras, contrarrelojes, derrapes, eliminatorias y persecuciones policiales. Un garaje con 30 coches, pintura, llantas y mejoras, una cámara de repetición y una interfaz en turco, inglés, español y catalán.
```

## Catalan (ca)

### Nom de l'app (20 / 30 characters)

```text
Street Empire Curses
```

### Subtítol (28 / 30 characters)

```text
Curses nocturnes sense xarxa
```

### Text promocional (166 / 170 characters)

```text
Corre de nit entre pluja i neó: més de 70 esdeveniments de curses, derrapatges, eliminatòries i persecucions policials a barris inspirats en Istanbul. Sense connexió.
```

### Paraules clau (99 / 100 characters)

```text
arcade,derrapatge,nitro,nit,pluja,garatge,tuning,persecució,policia,sense connexió,cotxes,conducció
```

### Descripció (2072 / 4000 characters)

```text
Street Empire és un joc arcade de curses urbanes ambientat en una ciutat que va del dia a la nit plujosa. Puja per una escala de curses clandestines al llarg de més de 70 esdeveniments: curses de circuit, contrarellotges, sessions de derrapatge, eliminatòries, duels contra caps i persecucions policials. Els esdeveniments se celebren de dia, a la posta de sol i en nits de pluja.

Les curses se celebren en barris fictius inspirats en Istanbul: Ortaköy, la carretera costanera del Bòsfor amb el seu pont penjant, Maslak amb les seves torres i el seu viaducte, Galata, Yildirim, Dolapdere, Taksim i Nisantasi. Alguns esdeveniments recorren el circuit en sentit invers i alguns capítols acaben amb un duel contra un cap.

Les curses són curtes i fàcils de llegir. Derrapa per omplir el nitro i gasta'l en una ràfega de velocitat quan la carretera s'obri. Els controls són tàctils.

Les curses de circuit t'enfronten a pilots rivals amb els seus propis cotxes i diferents nivells d'habilitat. Alguns esdeveniments afegeixen trànsit ambiental a la carretera.

Guanya curses per aconseguir diners i reputació. Els diners compren cotxes i millores de rendiment per al motor, els pneumàtics, el nitro i el pes. Els colors de pintura i de llantes són gratuïts al garatge. Cada esdeveniment de la carrera acaba en una pantalla de resultats amb estrelles: el primer lloc en dona tres, el podi dues i qualsevol arribada a la meta almenys una. Les contrarellotges i les sessions de derrapatge donen estrelles per batre temps o puntuacions fixats.

Els 30 cotxes són ficticis, des del cotxe bàsic de carrer fins a un hiperesportiu. La càmera de repetició torna a mostrar una cursa acabada amb plans a peu de pista, de persecució, de para-xocs i en òrbita.

A més, al joc:
- Controls tàctils, un menú de pausa amb ajustos i reinici
- Ajustos gràfics: Rendiment, Equilibrat i Qualitat
- Interfície en turc, anglès, espanyol i català
- Progrés desat al teu dispositiu

El joc és gratuït i funciona sense connexió. No té comptes, anuncis ni compres dins de l'aplicació, i no recull dades.
```

### Novetats (1.0) (281 characters, no fixed limit)

```text
Primera versió. Més de 70 esdeveniments en barris inspirats en Istanbul: curses, contrarellotges, derrapatge, eliminatòries i persecucions policials. Un garatge amb 30 cotxes, pintura, llantes i millores, una càmera de repetició i una interfície en turc, anglès, espanyol i català.
```

## Owner checks before this text is used

- The store name "Street Empire Racing" is a candidate from docs/brand/NAME_CHECK.md (the owner decides). Neither it nor the in-game brand "Street Empire" has had a trademark or availability check (RELEASE_CHECKLIST.md step 3). Do this before the name goes into App Store Connect.
- Stars, cash and upgrade claims are taken from events.gd and the design document. Confirm them in a real play session.
- The drift-to-nitro sentence comes from the design document. Confirm it in play.
- The ambient traffic sentence: events.gd turns traffic on for some events only. The text says "some events" on purpose.
- Replay camera and graphics presets are listed as features; confirm they are in the shipped build.
- The copy names no finishes, no paid paint or rims, and no car names beyond the in-game brand. Feature claims for drag mode, wheels, body kits, wraps, callsign plates and tuning dyno are not made: they are not built. GAME_DESIGN_DOCUMENT.md still lists some of them as planned modes; it needs an owner pass.
- Sprint and drag are not sold as modes. The store copy lists the real modes (circuit races, time trials, drift, elimination, boss duels, police pursuits) and does not use the word "sprint"; the in-game event names are a separate decision (i18n).
- The copy promises no heat levels, roadblocks, helicopters or special police units: the police mode is basic (police cars chase the player, the player escapes or is busted, some events ask the player to survive for a set time).
- No FPS, performance, battery or device claims are made. None were measured on an iPhone.
- docs/release/STORE_LISTING_DRAFT.md is superseded by this file and is kept only as history. Do not copy text from it.
- Store screenshots: seven English and seven Turkish ones (2556x1179, landscape, real game frames with the final camera) are on the page since 2026-12-14; a sheet of all 14 is docs/art/review/final_production/final_frames/store_page_2026-12-14.jpg. The frames in docs/release/screenshots/ are outdated (docs/release/screenshots/README.md); they were taken off the page.
- The Spanish (es-ES) and Catalan (ca) drafts were machine written and need a native reader before use.
