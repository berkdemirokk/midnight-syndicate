# Version 1.3.0: what is new, and how it earns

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
