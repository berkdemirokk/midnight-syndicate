# In-app purchases: the five packs, their texts and prices

Owner, 2026-12-15: "para kazanmalıyız unutma fiyatlandırma koymalıyız". The game stays free to download. It sells five
one-time packs (non-consumable), with no ads, no currency, no random reward and no subscription (owner decision of
2026-12-07, ROADMAP.md "After 1.0"). Code: `game/store/`, contents in `game/store/iap_catalog.gd`.

The owner approved the five US base prices on 15 December 2026. App Store Connect showed all five products in Prepare for Submission. The table describes the release candidate. Check each live localization, price and review screenshot before including products with version 1.0.

| Reference name | Product ID (`com.berkdemirok.midnightsyndicate.` +) | Contents | Price |
|---|---|---|---|
| Exclusive Paint Pack | `exclusive_paint_pack` | 8 extra paint colours | $0.99 |
| Starter Pack | `starter_pack` | Wildfire and two exclusive paints | $1.99 |
| VIP Collection | `vip_collection` | VIP badge, 4 metallic paints | $2.99 |
| Premium Car Collection | `premium_car_collection` | Windmere and Cassira | $4.99 |
| Legendary Collection | `legendary_collection` | Vantaro and three exclusive paints | $9.99 |

Type: Non-Consumable. Family Sharing: off. Pack cars are in the garage the moment the purchase is confirmed. Every pack
car can also be earned by racing.

## Display names and descriptions (Apple: name up to 30 characters, description up to 45)

| Product | English name | English description | Turkish name | Turkish description |
|---|---|---|---|---|
| exclusive_paint_pack | Exclusive Paint Pack | Eight extra colours for your cars | Özel Boya Paketi | Arabaların için sekiz özel renk |
| starter_pack | Starter Pack | Wildfire and two exclusive paints | Başlangıç Paketi | Wildfire ve iki özel boya |
| vip_collection | VIP Collection | VIP badge and four metallic paints | VIP Koleksiyonu | VIP rozeti ve dört metalik boya |
| premium_car_collection | Premium Car Collection | Unlock Windmere and Cassira | Premium Araba Koleksiyonu | Windmere ve Cassira’yı aç |
| legendary_collection | Legendary Collection | Vantaro and three exclusive paints | Efsane Koleksiyon | Vantaro ve üç özel boya |

## Review notes (the same for all five)

```text
One-time, non-consumable purchase. To see it: main menu > STORE (gold button under the cash display on the right). The
contents are added to the garage as soon as the purchase is confirmed. RESTORE PURCHASES is at the bottom of the same
screen. Every car can also be earned by racing; nothing paid is random.
```

## What each step needs

1. US base prices approved on 15 December 2026.
2. All five US prices saved in App Store Connect on 15 December 2026. English and Turkish descriptions checked against the packs and corrected for Starter, Premium and Legendary. Device prices still need verification.
3. A TestFlight build with the StoreKit plugin: build 62 (first one with the shop) through build 64 predate the final purchase and cockpit changes. Test on the new build.
4. On the owner's iPhone: STORE shows five prices, one purchase (TestFlight purchases are free), RESTORE PURCHASES, and a
   screenshot of the STORE screen for Apple's review. **Pending** on the new build.
5. The store texts and the public privacy and support pages changed at the same time as the build (they say "no in-app
   purchases" today). Ready on the local branch `pages-iap-2026-12-15` (abfc9c900); the `pages` branch changes only with
   the owner's yes.
6. Version and products submitted together.
