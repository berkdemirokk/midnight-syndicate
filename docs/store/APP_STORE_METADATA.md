# App Store metadata: Street Empire

Draft for the five-car build. These changes have not been submitted. The English and Turkish copy saved in December 2026 described the earlier catalog. The Spanish and Catalan listings remain drafts. Compare the live fields again before review.
Character counts are Python len() of the exact text in each block (Unicode code points, so Turkish letters count as one).
The release includes 73 Istanbul events and five cars in CarCatalog.DEFAULT_CARS. The legacy catalog preserves past ownership. The 12 Barcelona events are for development.

Sources include game/race/events.gd, game/vehicles/car_catalog.gd, game/store/iap_catalog.gd and game/net/net_config.gd. Use the in-game place names in game/ui/i18n.gd.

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
- Optional purchases include five one-time packs. See [the pack details](IN_APP_PURCHASES.md). Build 54 predated the store.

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

### Description (1799 / 4000 characters)

```text
Street Empire is an arcade street racing game set in a city that runs from daylight to rainy night. Climb an underground racing ladder through more than 70 events: circuit races, time trials, drift sessions, elimination runs, boss duels and police pursuits. Events run in daylight, at sunset and on rainy nights.

Races take place in fictional districts inspired by Istanbul: Ortaköy, the Bosphorus coast road with its suspension bridge, Maslak with its towers and viaduct, Galata, Yildirim, Dolapdere, Taksim and Nisantasi. Some events run the track in reverse, and some chapters end with a boss duel.

Races are short and easy to read. Drift to fill your nitro, then spend it on a burst of speed when the road opens up. The controls are touch based.

Circuit races put you against rival drivers in their own cars, with different skill levels. Some events add ambient traffic to the road.

Win races to earn cash and reputation. Spend cash on cars, engine upgrades, tyres, nitro and weight reduction. Choose standard paint and rim colours for free. Earn stars for your finishing position, your time or your drift score, depending on the event.

Race five fictional cars, from a street starter to a hypercar. The replay camera shows a finished race again with trackside, chase, bumper and orbit shots.

Also in the game:
- Touch controls, a pause menu with settings and restart
- Graphics presets: Performance, Balanced and Quality
- Interface in Turkish, English, Spanish and Catalan
- Progress saved on your device

Download for free and play Career offline. Optional multiplayer connects players directly and shares race data between devices. One-time purchases unlock cars or special paint colours. You can also earn all five cars by racing. There are no ads and you can play without an account.
```

### What's new in 1.0 (253 characters, no fixed limit)

```text
First release. More than 70 events in Istanbul-inspired districts: races, time trials, drift, elimination and police pursuits. A garage with five cars, paint, rims and upgrades, a replay camera, and an interface in Turkish, English, Spanish and Catalan.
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

### Açıklama (1899 / 4000 characters)

```text
Street Empire, gündüzden yağmurlu geceye uzanan bir şehirde geçen arcade sokak yarışı oyunu. Yer altı yarış merdiveninde tırmanın: pist yarışları, zamana karşı yarışlar, drift oturumları, eleme turları, patron düellosu ve polis kovalamacalarından oluşan 70'ten fazla etkinlik. Etkinlikler gündüz, gün batımında ve yağmurlu gecelerde yapılır.

Yarışlar, İstanbul'dan esinlenilmiş kurgusal bölgelerde yapılır: Ortaköy, köprülü sahil yolu Boğaz, gökdelenleri ve viyadüğüyle Maslak, Galata, Yıldırım, Dolapdere, Taksim ve Nişantaşı. Bazı etkinlikler pisti ters yönde sürer; bazı bölümler patron düellosuyla biter.

Yarışlar kısa ve okunabilir. Drift yaparak nitro doldurun, yol açıldığında hız patlaması için kullanın. Kontroller dokunmatik ekran üzerinden çalışır.

Pist yarışlarında farklı beceri seviyelerinde, kendi arabalarıyla yarışan rakipler bulunur. Bazı etkinliklerde yoldaki trafik de sürüşe eşlik eder.

Yarışlarda para ve itibar kazanın. Kazancınızla araba alın, motoru, lastikleri ve nitroyu geliştirin ya da aracınızı hafifletin. Standart boya ve jant renklerini ücretsiz seçebilirsiniz. Etkinliğe göre bitiş sıranız, süreniz veya drift puanınız size yıldız kazandırır.

İlk sokak otomobilinizden hiper otomobile kadar beş kurgusal araçla yarışın. Tekrar kamerası, bitirdiğiniz yarışı pist kenarı, takip, tampon ve yörünge çekimleriyle yeniden gösterir.

Oyunda ayrıca:
- Dokunmatik kontroller; ayarlar ve yeniden başlatma seçenekli duraklatma menüsü
- Grafik ayarları: Performans, Dengeli ve Kalite
- Türkçe, İngilizce, İspanyolca ve Katalanca arayüz
- İlerlemenin cihazınızda kaydedilmesi

Oyunu ücretsiz indirin ve kariyeri çevrimdışı oynayın. İsteğe bağlı çok oyunculu yarışlarda cihazlar doğrudan bağlanır ve yarış verilerini paylaşır. Tek seferlik satın alımlarla araba veya özel boya renkleri açabilirsiniz. Beş aracı da yarışarak kazanabilirsiniz. Reklam yoktur ve hesap gerekmez.
```

### Yenilikler (1.0) (242 characters, no fixed limit)

```text
İlk sürüm. İstanbul'dan esinlenen bölgelerde 70'ten fazla etkinlik: yarış, zamana karşı, drift, eleme ve polis kovalamacası. Beş araba, boya, jant ve yükseltmeler için garaj, tekrar kamerası, Türkçe, İngilizce, İspanyolca ve Katalanca arayüz.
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

### Descripción (2108 / 4000 characters)

```text
Street Empire es un juego arcade de carreras urbanas ambientado en una ciudad que va del día a la noche lluviosa. Sube por una escalera de carreras clandestinas a lo largo de más de 70 eventos: carreras en circuito, contrarrelojes, sesiones de derrape, eliminatorias, duelos contra jefes y persecuciones policiales. Los eventos se disputan de día, al atardecer y en noches de lluvia.

Las carreras se disputan en barrios ficticios inspirados en Estambul: Ortaköy, la carretera costera del Bósforo con su puente colgante, Maslak con sus torres y su viaducto, Galata, Yildirim, Dolapdere, Taksim y Nisantasi. Algunos eventos recorren el circuito en sentido inverso y algunos capítulos terminan con un duelo contra un jefe.

Las carreras son cortas y fáciles de leer. Derrapa para llenar el nitro y gástalo en una ráfaga de velocidad cuando la carretera se abra. Los controles son táctiles.

Las carreras en circuito te enfrentan a pilotos rivales con sus propios coches y distintos niveles de habilidad. Algunos eventos añaden tráfico ambiental a la carretera.

Gana dinero y reputación en las carreras. Compra coches y mejora el motor, los neumáticos y el nitro o reduce el peso del coche. Los colores básicos de carrocería y llantas son gratis. Según la prueba, ganas estrellas por tu posición, tu tiempo o tu puntuación de derrape.

Pilota cinco coches ficticios, desde un coche de calle hasta un hiperdeportivo. La cámara de repetición muestra de nuevo una carrera terminada con planos a pie de pista, de persecución, de parachoques y en órbita.

Además, en el juego:
- Controles táctiles, un menú de pausa con ajustes y reinicio
- Ajustes gráficos: Rendimiento, Equilibrado y Calidad
- Interfaz en turco, inglés, español y catalán
- Progreso guardado en tu dispositivo

Descarga el juego gratis y juega al modo Carrera sin conexión. En el modo multijugador opcional, los dispositivos se conectan directamente y comparten datos de la carrera. Las compras de pago único desbloquean coches o colores especiales. También puedes conseguir los cinco coches compitiendo. No hay anuncios ni hace falta una cuenta.
```

### Novedades (1.0) (280 characters, no fixed limit)

```text
Primera versión. Más de 70 eventos en barrios inspirados en Estambul: carreras, contrarrelojes, derrapes, eliminatorias y persecuciones policiales. Un garaje con cinco coches, pintura, llantas y mejoras, una cámara de repetición y una interfaz en turco, inglés, español y catalán.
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

### Descripció (2081 / 4000 characters)

```text
Street Empire és un joc arcade de curses urbanes ambientat en una ciutat que va del dia a la nit plujosa. Puja per una escala de curses clandestines al llarg de més de 70 esdeveniments: curses de circuit, contrarellotges, sessions de derrapatge, eliminatòries, duels contra caps i persecucions policials. Els esdeveniments se celebren de dia, a la posta de sol i en nits de pluja.

Les curses se celebren en barris fictius inspirats en Istanbul: Ortaköy, la carretera costanera del Bòsfor amb el seu pont penjant, Maslak amb les seves torres i el seu viaducte, Galata, Yildirim, Dolapdere, Taksim i Nisantasi. Alguns esdeveniments recorren el circuit en sentit invers i alguns capítols acaben amb un duel contra un cap.

Les curses són curtes i fàcils de llegir. Derrapa per omplir el nitro i gasta'l en una ràfega de velocitat quan la carretera s'obri. Els controls són tàctils.

Les curses de circuit t'enfronten a pilots rivals amb els seus propis cotxes i diferents nivells d'habilitat. Alguns esdeveniments afegeixen trànsit ambiental a la carretera.

Guanya diners i reputació a les curses. Compra cotxes i millora el motor, els pneumàtics i el nitro o redueix el pes del cotxe. Els colors bàsics de la carrosseria i les llantes són gratuïts. Segons la prova, guanyes estrelles per la posició, el temps o la puntuació de derrapatge.

Pilota cinc cotxes ficticis, des d’un cotxe de carrer fins a un hiperesportiu. La càmera de repetició torna a mostrar una cursa acabada amb plans a peu de pista, de persecució, de para-xocs i en òrbita.

A més, al joc:
- Controls tàctils, un menú de pausa amb ajustos i reinici
- Ajustos gràfics: Rendiment, Equilibrat i Qualitat
- Interfície en turc, anglès, espanyol i català
- Progrés desat al teu dispositiu

Descarrega el joc de franc i juga al mode Carrera sense connexió. En el mode multijugador opcional, els dispositius es connecten directament i comparteixen dades de la cursa. Les compres de pagament únic desbloquegen cotxes o colors especials. També pots aconseguir els cinc cotxes competint. No hi ha anuncis ni cal cap compte.
```

### Novetats (1.0) (283 characters, no fixed limit)

```text
Primera versió. Més de 70 esdeveniments en barris inspirats en Istanbul: curses, contrarellotges, derrapatge, eliminatòries i persecucions policials. Un garatge amb cinc cotxes, pintura, llantes i millores, una càmera de repetició i una interfície en turc, anglès, espanyol i català.
```

## Owner checks before this text is used

- Check the listing name and rights before release. See docs/brand/NAME_CHECK.md.
- Stars, cash and upgrade claims are taken from events.gd and the design document. Confirm them in a real play session.
- The drift-to-nitro sentence comes from the design document. Confirm it in play.
- The ambient traffic sentence: events.gd turns traffic on for some events only. The text says "some events" on purpose.
- Replay camera and graphics presets are listed as features; confirm they are in the shipped build.
- Compare the paid paint colours and cars with the five pack descriptions. Verify the privacy policy and purchase flow on an iPhone before submission.
- Sprint and drag are not sold as modes. The store copy lists the real modes (circuit races, time trials, drift, elimination, boss duels, police pursuits) and does not use the word "sprint"; the in-game event names are a separate decision (i18n).
- The copy promises no heat levels, roadblocks, helicopters or special police units: the police mode is basic (police cars chase the player, the player escapes or is busted, some events ask the player to survive for a set time).
- No FPS, performance, battery or device claims are made. None were measured on an iPhone.
- docs/release/STORE_LISTING_DRAFT.md is superseded by this file and is kept only as history. Do not copy text from it.
- Store screenshots: seven English and seven Turkish ones (2556x1179, landscape, real game frames with the final camera) are on the page since 2026-12-14; a sheet of all 14 is docs/art/review/final_production/final_frames/store_page_2026-12-14.jpg. The frames in docs/release/screenshots/ are outdated (docs/release/screenshots/README.md); they were taken off the page.
- The Spanish (es-ES) and Catalan (ca) drafts were machine written and need a native reader before use.
