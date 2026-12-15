# In-app purchases: the five packs, their texts and prices

Owner, 2026-12-15: "para kazanmalıyız unutma fiyatlandırma koymalıyız". The game stays free to download. It sells five
one-time packs (non-consumable), with no ads, no currency, no random reward and no subscription (owner decision of
2026-12-07, ROADMAP.md "After 1.0"). Code: `game/store/`, contents in `game/store/iap_catalog.gd`.

App Store Connect, 2026-12-15: the Paid Apps Agreement, the bank account and the tax forms are active. The five products
exist as drafts ("Prepare for Submission") with the names, descriptions (English and Turkish) and review notes below, all
175 countries, Family Sharing off. **Missing on each: the price and the review screenshot.** Nothing was submitted. Apple:
the first in-app purchase must be submitted together with an app version.

**Prices are a proposal until the owner says yes.** Base storefront: United States (USD); Apple sets the other currencies.

| Reference name | Product ID (`com.berkdemirok.midnightsyndicate.` +) | Contents | Price |
|---|---|---|---|
| Exclusive Paint Pack | `exclusive_paint_pack` | 8 extra paint colours | $0.99 |
| Starter Pack | `starter_pack` | Kumo (250 km/h), Hardline (262), Ironclad (268) | $1.99 |
| VIP Collection | `vip_collection` | VIP badge, 4 metallic paints | $2.99 |
| Premium Car Collection | `premium_car_collection` | Falke RS (316), Kante GT (312), Windmere (314) | $4.99 |
| Legendary Collection | `legendary_collection` | Furore (326), Lumessa (330), Cassira (338) | $9.99 |

Type: Non-Consumable. Family Sharing: off. Pack cars are in the garage the moment the purchase is confirmed. Every pack
car can also be earned by racing.

## Display names and descriptions (Apple: name up to 30 characters, description up to 45)

| Product | English name | English description | Turkish name | Turkish description |
|---|---|---|---|---|
| exclusive_paint_pack | Exclusive Paint Pack | Eight extra colours for your cars | Özel Boya Paketi | Arabaların için sekiz özel renk |
| starter_pack | Starter Pack | Three fast cars for your career start | Başlangıç Paketi | Kariyerin başı için üç hızlı araba |
| vip_collection | VIP Collection | VIP badge and four metallic paints | VIP Koleksiyonu | VIP rozeti ve dört metalik boya |
| premium_car_collection | Premium Car Collection | Three sports and GT cars over 310 km/h | Premium Araba Koleksiyonu | 310 km/sa üstü üç spor ve GT araba |
| legendary_collection | Legendary Collection | Three supercars over 325 km/h | Efsane Koleksiyon | 325 km/sa üstü üç süper araba |

## Review notes (the same for all five)

```text
One-time, non-consumable purchase. To see it: main menu > STORE (gold button under the cash display on the right). The
contents are added to the garage as soon as the purchase is confirmed. RESTORE PURCHASES is at the bottom of the same
screen. Every car can also be earned by racing; nothing paid is random.
```

## What each step needs

1. The owner's yes to the price list. Open.
2. The prices in App Store Connect. A test build shows a product only once it has a price, up to one hour later.
3. A TestFlight build with the StoreKit plugin: build 62 (first one with the shop) and build 63 (`ios-release-4`, all lanes).
4. On the owner's iPhone: STORE shows five prices, one purchase (TestFlight purchases are free), RESTORE PURCHASES, and a
   screenshot of the STORE screen for Apple's review. **NOT RUN**: no purchase has ever been made on a device.
5. The store texts and the public privacy and support pages changed at the same time as the build (they say "no in-app
   purchases" today). Ready on the local branch `pages-iap-2026-12-15` (abfc9c900); the `pages` branch changes only with
   the owner's yes.
6. Version and products submitted together.
