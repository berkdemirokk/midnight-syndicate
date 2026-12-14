# G1: Name and trademark search guide (owner)

Track G1 of `docs/superpowers/plans/2026-12-07-release-to-90.md`. Closes RELEASE_CHECKLIST step 3 and BLOCKERS B18.
Prepared 2026-12-07. Nothing was searched, filed, reserved or paid for by an agent. This is not legal advice.
Earlier web screens (not legal searches): `docs/brand/NAME_CHECK.md` (app name, 2026-11-28),
`docs/design/VEHICLE_BRANDS.md` "Trademark status" (makers and models, 2026-12-06).

## 1. Where to search (all free to search; filing costs money and is the owner's decision)

| Register | Link | Covers | How |
|---|---|---|---|
| TURKPATENT | https://www.turkpatent.gov.tr (Marka Araştırma, needs e-Devlet login) | Türkiye | "Benzer marka araştırması", word mark, classes 9 and 41 |
| EUIPO eSearch plus | https://euipo.europa.eu/eSearch/ | EU trade marks | Trade marks, word, "contains" and fuzzy search |
| TMview | https://www.tmdn.org/tmview/ | EU + national offices of 70+ countries (includes Türkiye and many EU states) | One search covers most of Europe; filter "Nice class" 9, 41 |
| USPTO Trademark Search | https://tmsearch.uspto.gov/ | USA | Wordmark search, live and dead marks, classes 9 and 41 (also 28 for toys) |
| WIPO Global Brand Database | https://branddb.wipo.int/ | International (Madrid) registrations | Brand name, Nice class 9, 41 |
| App Store | App Store app on an iPhone, and App Store Connect "New App" name field | Store-name uniqueness | Apple refuses a name already used by another app |

Links were written from knowledge on 2026-12-07 and not opened in this session; if one moved, search the office name.

Nice classes to check: **9** (downloadable game software), **41** (entertainment, online game services).
Optional **28** (toy cars, if merchandise is ever planned).

## 2. What to search, in priority order

| Priority | Name | Why it matters | Known screen result |
|---|---|---|---|
| 1 | STREET EMPIRE | App and in-game brand; appears on every screen | App Store has "Street Empire Life Simulator" (iPad, tycoon). No USPTO games hit in a web screen. HIGH risk as the bare store name |
| 1 | STREET EMPIRE RACING | Store-name candidate (20 characters) | not searched |
| 1 | STREET EMPIRE: ISTANBUL RACING | Store-name fallback (30 characters, Apple's limit) | not searched |
| 2 | VEXRON, BLACKRIDGE, AEROVANE, KAIROVA, RAVENHOLT, VOLTRONE, NIGHTFORGE | The seven car makers shown in the garage and store | web screen: Vexron, Blackridge, Aerovane, Nightforge "weak"; Kairova, Ravenholt, Voltrone "clear" |
| 3 | NOCTRA, KESTREL, ARDEN BAY | Older maker and city names. Removed from everything a player sees on 2026-12-08; they remain only in internal ids and old documents | not searched as marks |
| 3 | Model names: Phantom, Valkyr, Eclipse, Velocity, Raze, Obsidian, Pulse, Apex, Raptor, Outlaw, Havoc, Nemesis, Surge, Sovereign, Ronin, Spectre, Valiance, Katana, Shogun, Warden, Cinder, Volt, Amp, Watt | Shown next to the maker | Common words; the risk is a car maker using the same word for a car. Search them together with the maker (e.g. "Aerovane Phantom") and alone in class 12 (vehicles) on USPTO and TMview |

Note "Aerovane": a 1973 GM concept car used the name. A concept name is usually not a live mark, but look for a live
GM filing in class 12 and 28 on USPTO.

## 3. How to read a result

- **Stop sign**: a live mark (registered or pending) with the same or confusingly similar word in class 9 or 41 in a
  market you sell in. Change the name, or ask a lawyer before release.
- **Caution**: same word in another class (e.g. clothing), a dead/expired mark, or a different second word
  ("Street Racing Syndicate"). Usually fine for an indie game; note it.
- **Clear**: nothing close in 9, 41 (and 12 for car names).
- Write each search into the table in section 4 (date, register, query, top hit, verdict). That table is the
  evidence for RELEASE_CHECKLIST step 3. "Trademark cleared" may only be said after it is filled.

## 4. Record (owner fills in)

| Date | Register | Query | Classes | Top hit (owner, status, class) | Verdict |
|---|---|---|---|---|---|
| | TURKPATENT | STREET EMPIRE | 9, 41 | | |
| | TMview | STREET EMPIRE | 9, 41 | | |
| | USPTO | STREET EMPIRE | 9, 41 | | |
| | WIPO | STREET EMPIRE | 9, 41 | | |
| | App Store Connect | chosen store name | - | name accepted / refused | |
| | TMview + USPTO | each of the 7 makers | 9, 12, 41 | | |

## 5. Owner decisions that follow

1. Pick the store name (30 characters max). The in-game brand can stay STREET EMPIRE even if the store name gets a
   second part. The bundle id stays `com.berkdemirok.midnightsyndicate` whatever the name is.
2. Reserve it by creating the App Store Connect app record (step 6). An app record without a build holds the name.
3. Any maker marked "stop sign": tell the lead; renaming is a text + texture job (VEHICLE_BRANDS.md has the mapping).
4. Registering your own mark (TURKPATENT filing) is optional and costs money: owner only.
