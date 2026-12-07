# Car names: proposal (2026-12-07)

Owner order: "don't forget the car names". This is a proposal only. Nothing is applied until the owner approves.
When approved, only `game/vehicles/car_brands.gd` `MODELS` changes, plus each spec's `display_name`
(tests/test_car_brands.gd keeps them equal). Car ids, saves, upgrades and career stay the same.

## Why change them
Several current model names are real cars that are on sale now or were sold before. The game must not ship them
(CLAUDE.md: no real makes or models, no trademarks):

| Current | Real product with the same name |
|---|---|
| Phantom, Spectre | Rolls-Royce Phantom, Rolls-Royce Spectre |
| Eclipse, Shogun | Mitsubishi Eclipse, Mitsubishi Shogun |
| Raptor | Ford F-150 Raptor |
| Katana | Suzuki Katana (motorcycle) |
| Volt | Chevrolet Volt |
| Sovereign | Daimler / Jaguar Sovereign |

The rest (Velocity, Valkyr, Outlaw, Havoc, Nemesis, Surge, Apex, Amp, Watt) are generic words that many games and
products already use, so they feel cheap. The proposal gives each maker a voice of its own:

- **Aerovane** (Italian exotics): coined Italian-sounding names.
- **Vexron** (German sport): German words plus motorsport trims.
- **Blackridge** (American muscle): blunt American nouns.
- **Ravenholt** (British GT): English place and bird names.
- **Kairova** (Japanese performance): Japanese nature words.
- **Voltrone** (French electric): light and energy words.
- **Nightforge** (Turkish heritage): the Turkish winds and sea, with Mk numerals.

Each name is short and has no ş, ğ or ı, so it reads the same in Turkish and English. Each name below was checked
from memory against car names I know. That is not a legal clearance: the owner's trademark check is still needed
before release (docs/design/VEHICLE_BRANDS.md).

## The 30 cars

| # | id | Class | Maker | Current | Proposed | Reasoning |
|---|---|---|---|---|---|---|
| 1 | noctra_sable | street | Kairova | Katana | **Kagero** | Japanese "heat haze": the starter car shimmers on the night road; drops the Suzuki clash |
| 2 | kestrel_lynx | sport | Kairova | Shogun R | **Tenryu R** | "Heaven dragon": a rank above the starter, keeps the R trim; drops the Mitsubishi clash |
| 3 | bosfor_vali | street | Kairova | Warden | **Kiri** | "Mist": a quiet, cheap street car, two syllables in both languages |
| 4 | atmaca_modified | classic | Kairova | Cinder D | **Hotaru D** | "Firefly": the small tuner sedan with its glow kit; the D (drift) trim stays |
| 5 | noctra_vela | hatch | Voltrone | Volt S | **Lumen S** | Unit of light: keeps the electric-unit voice without the Chevrolet name |
| 6 | bosfor_serce | hatch | Voltrone | Amp R | **Flux R** | Magnetic flux: short and punchy for the quick hatch |
| 7 | bosfor_kivilcim | hatch | Voltrone | Watt E | **Arc E** | Electric arc: the entry EV, three letters, reads well on the small card |
| 8 | arden_bruiser | muscle | Blackridge | Outlaw | **Ironclad** | An armoured warship: suits the heavy, blunt coupe |
| 9 | arden_shaker | muscle | Blackridge | Havoc | **Stampede** | The sound of the big V8 pack at the start |
| 10 | arden_havoc | muscle | Blackridge | Nemesis | **Wildfire** | Fast and hot; reads well as a boss car |
| 11 | arden_ramjet | street | Blackridge | Surge | **Hardline** | Street muscle with no compromise: the cheapest Blackridge |
| 12 | noctra_sovereign | sport | Ravenholt | Sovereign | **Ashcombe** | English country-house name: refined, and drops the Daimler clash |
| 13 | noctra_meridian | gt | Ravenholt | Ronin | **Halcyon** | A calm-weather kingfisher: a long-legged GT |
| 14 | noctra_azure | gt | Ravenholt | Spectre | **Windmere** | Lake-district sound, matches the green-and-silver maker; drops the Rolls-Royce clash |
| 15 | noctra_regent | sport | Ravenholt | Valiance | **Marlowe** | A British surname as a model name: gentlemanly, easy to say in Turkish |
| 16 | noctra_titan | super | Vexron | Obsidian R9 | **Stahl R9** | German "steel": the hard edge of the range; the R9 trim stays |
| 17 | noctra_volta | gt | Vexron | Pulse GT-X | **Funke GT-X** | German "spark": the lively GT, keeps the GT-X trim |
| 18 | kestrel_gtr | gt | Vexron | Apex GT-R | **Kante GT-R** | German "edge": a track GT on the limit |
| 19 | kestrel_marten | sport | Vexron | Raptor RS | **Falke RS** | German "falcon": the light sport car; drops the Ford clash |
| 20 | kestrel_revenant | hyper | Aerovane | Phantom | **Vantaro** | Coined Italian sound for the top car: rare, fast and expensive |
| 21 | bosfor_yildirim | hyper | Aerovane | Valkyr | **Aurelion** | Golden and regal, matches the maker's gold accent |
| 22 | kestrel_apex | super | Aerovane | Eclipse | **Cassira** | Soft, exotic coined name for the 60 000 car; drops the Mitsubishi clash |
| 23 | kestrel_vanta | super | Aerovane | Velocity | **Altessa** | "Highness" in feel: the first supercar the player can earn |
| 24 | kestrel_strike | super | Aerovane | Raze | **Furore** | Italian "uproar": the loud, angular one |
| 25 | bosfor_kartal | classic | Nightforge | Raze Mk II | **Boran Mk II** | Turkish "storm wind": the strongest heritage car |
| 26 | bosfor_lale | classic | Nightforge | Eclipse Mk I | **Lodos Mk I** | The warm south-west Istanbul wind |
| 27 | bosfor_galata | classic | Nightforge | Phantom Mk I | **Poyraz Mk I** | The north wind over the Bosphorus: the first of a pair |
| 28 | bosfor_moda | classic | Nightforge | Phantom Mk II | **Poyraz Mk II** | Second of the pair: the Mk numeral keeps the family |
| 29 | bosfor_pera | classic | Nightforge | Valkyr Mk I | **Meltem Mk I** | The summer sea breeze: the cheap, friendly classic |
| 30 | bosfor_sahil | classic | Nightforge | Velocity Mk I | **Yakamoz Mk I** | Turkish for the sparkle on the night sea: the coastal classic |

The traffic-only `atmaca_stock` (Kairova Cinder) would become **Hotaru**, to match row 4.

## Owner decisions
1. Approve, strike out, or replace names row by row.
2. The makers stay as they are (Vexron, Blackridge, Aerovane, Kairova, Ravenholt, Voltrone, Nightforge) unless you
   say otherwise.
3. After approval: apply the names, update docs/design/VEHICLE_BRANDS.md, run tests/test_car_brands.gd on CI, and
   recapture the garage and menu frames.
