# Vehicle brands (2026-11-30)

Seven fictional car makers replace the old Noctra / Kestrel / Arden / Bosfor / Velmar names. The source of truth is
`game/vehicles/car_brands.gd` (`CarBrands`). The car ids are unchanged, so saves, owned cars, upgrades and career
progress are unaffected. Each spec's `display_name` is kept equal to `CarBrands.display_name(id)`, and
`game/tests/test_car_brands.gd` checks that.

Emblems and wordmarks: `game/assets/branding/brands/<brand>_emblem.svg`, `<brand>_wordmark.svg`. The review sheets
are in `docs/design/brands/`.

## Trademark status

Every brand and model name was web-searched on 2026-11-30 for real car or motorcycle makers, real production or
concept model names (including Turkish makes) and close sound-alikes. Two rounds were run, and names with a real
conflict were replaced: Strale, Furore, Cresta, Aeris, Tremor, Arashi, Kiri, Strom, Moda, Lampo, Fiamma, Saetta,
Brise and Orvelle (ORVEL vehicle mark).

- `clear`: nothing relevant was found.
- `weak`: there is only a distant sound-alike or a fictional or game use.

**Neither is a legal clearance.** Before the App Store release, the owner needs a trademark search in TURKPATENT,
EUIPO and USPTO for the seven maker names. Until then the names are provisional.

## Makers

| Maker | Inspired by | Segment | Design language | Model naming | Status |
|---|---|---|---|---|---|
| Ardore | Italy (Modena) | hypercar, supercar | low wedge, red and gold, high-contrast italic type | Italian elemental nouns | weak (historic Ardita, Ardent) |
| Ashcombe | England | luxury GT, saloon | British racing green, engraved serif caps | Yorkshire place names | clear |
| Gallatin | USA (Detroit) | muscle | navy and red, blocky slab type | workshop tools | weak (car dealers in Gallatin, TN) |
| Shinryu | Japan | JDM, tuner, sport | white and red, sharp geometric type | Japanese nature words, R/D variant letter | clear |
| Marigny | France | hot hatch, small EV | blue and yellow, rounded modern type | French small-nature words, R/S/e letter | clear |
| Vossberg | Germany | sports coupe, SUV, electric GT | silver and blue, strict grotesk | German weather and landscape nouns | clear |
| Lodos | Turkey (Istanbul) | heritage classics | cream and burgundy, 1950s art deco | Istanbul winds, coast and flowers | clear |

## Catalog

| Car id | Old name | Maker | Model | Segment | Model status |
|---|---|---|---|---|---|
| bosfor_yildirim | Bosfor Yildirim | Ardore | Vampa | hyper | clear |
| kestrel_revenant | Kestrel Revenant | Ardore | Vortice | hyper | weak (Vortice ventilation brand, Vortex parts) |
| kestrel_vanta | Kestrel Vanta | Ardore | Rombo | super | clear |
| kestrel_strike | Kestrel Strike | Ardore | Favilla | super | clear |
| kestrel_apex | Kestrel Apex | Ardore | Tromba | super | clear |
| noctra_meridian | Noctra Meridian | Ashcombe | Calder | gt | clear |
| noctra_regent | Noctra Regent | Ashcombe | Ellerby | sport (luxury saloon) | clear |
| noctra_sovereign | Noctra Sovereign | Ashcombe | Ravenscar | sport (super saloon) | clear |
| noctra_azure | Noctra Azure | Ashcombe | Kelham | gt | clear (Thornley Kelham is a restorer) |
| arden_bruiser | Arden Bruiser | Gallatin | Sledge | muscle | clear |
| arden_havoc | Arden Havoc | Gallatin | Anvil | muscle | weak (one-off customs nicknamed Anvil) |
| arden_shaker | Arden Shaker | Gallatin | Mallet | muscle | clear |
| arden_ramjet | Arden Ramjet | Gallatin | Ironclad | street | weak (fictional forum brand) |
| noctra_sable | Noctra Sable R | Shinryu | Tenko R | street (starter) | clear |
| atmaca_modified | Velmar Strix S | Shinryu | Kumo D | classic (drift sedan) | clear |
| atmaca_stock | Velmar Strix | Shinryu | Kumo | traffic only | clear |
| kestrel_lynx | Kestrel Lynx | Shinryu | Tsuki | sport | clear |
| bosfor_vali | Bosfor Vali | Shinryu | Kaede | street | clear |
| noctra_vela | Noctra Vela | Marigny | Voile R | hatch | clear |
| bosfor_serce | Bosfor Serçe | Marigny | Moineau S | hatch | clear |
| bosfor_kivilcim | Bosfor Kıvılcım | Marigny | Lucette e | hatch (EV) | clear |
| kestrel_marten | Kestrel Marten | Vossberg | Elster | sport | clear |
| noctra_titan | Noctra Titan | Vossberg | Gipfel | super (SUV) | clear |
| noctra_volta | Noctra Volta | Vossberg | Donner | gt (electric) | clear |
| kestrel_gtr | Kestrel GT | Vossberg | Funkel GT | gt (electric) | clear |
| bosfor_kartal | Bosfor Kartal | Lodos | Rüzgar | classic | clear |
| bosfor_lale | Bosfor Lale | Lodos | Sümbül | classic | clear |
| bosfor_galata | Bosfor Galata | Lodos | Galata | classic | clear (place name) |
| bosfor_moda | Bosfor Moda | Lodos | Liman | classic | clear |
| bosfor_pera | Bosfor Pera | Lodos | Ufuk | classic | clear |
| bosfor_sahil | Bosfor Sahil | Lodos | Kumsal | classic | clear |

Police and traffic vehicles have no maker and keep their generic names.

"Noctra Cyclon" (the car in the owner's garage reference image) is not a car in this game. The reference image
`Sokak İmparatorluğu: Noctra Cyclon Garajı.png` and the comparison `image(6).png` are not in the repository or the
working folders. The garage work is judged against the written brief until they are added.
