# StoreKit sandbox test

Update 2026-12-15: the shop is on (4b4b25124, owner's order) and every `ios-release-N` build contains the StoreKit plugin
(first one: build 62). The five products exist in App Store Connect without prices. Pack cars are in the garage at once,
with no reputation gate. Current texts and prices: `docs/store/IN_APP_PURCHASES.md`. A device purchase: NOT RUN.

Status 2026-12-01: GDScript layer, shop screen and mock-store tests are done and pass on Windows. The real StoreKit path has NOT run:
no Mac, no App Store Connect access, no device here. Every step below marked BLOCKED needs the owner.

## What is built

- `game/store/iap_service.gd` (autoload `IAPService`): purchase, restore, pending (Ask to Buy), cancel, failure, duplicate transaction
  (idempotent by transaction id), start-up re-grant. Prices are the strings StoreKit returns; nothing is hard-coded.
- Backends: `iap_backend_apple.gd` (the `InAppStore` singleton, only on a device build) and `iap_backend_mock.gd`
  (debug build AND `--iap-mock` flag only; `IAPService.pick()` never returns it in a release export; test_iap covers this).
- Entitlements: `profile["iap"] = {v, products[], tx[]}` in the normal save (`GameState.iap_record`). Old saves have no key and load as empty.
  Save version is not bumped. Cars of an owned product are re-granted at every start.
- Shop: `game/ui/menus/store_menu.tscn`, reached from a STORE button on the main menu. The button appears only when a store exists
  (Apple plugin on iOS, or `--iap-mock` in a debug build). Restore button, Terms (Apple standard EULA) and Privacy links, loading and error
  states with retry, TR/EN. Garage paint page gets the owned colours appended (`garage_hud.gd _paints()`).
- iOS plugin: `.github/workflows/build-ios.yml` clones godot-ios-plugins `inappstore` (MIT) at pinned commit
  `caafb2c7fbfb5c72a64f163c76449274fa49abaa`, clones Godot `4.7.2-stable` source for the headers, applies `tools/ios/patch_inappstore.py`
  (adds the NSError code so a cancel is not shown as a failure, and reports Ask to Buy as `deferred`), builds `.xcframework` for release and
  debug, drops them with the `.gdip` into `game/ios/plugins/` (git-ignored), switches `plugins/InAppStore=true` on in the iOS preset, and
  fails the job if the plugin is missing from the exported Xcode project. No binary is committed and no tag was pushed.
  UNVERIFIED: the upstream README says it builds for 4.4 to 4.6; building it against 4.7.2 headers has not been run. If the CI step fails,
  the log names the step; the fix is usually a header path or a C++ flag in the plugin SConstruct.
- The patch was tested on Windows against the real upstream `in_app_store.mm`: both edits apply once, and a second run refuses.

## Products (cosmetic or time-saver only)

All non-consumable. Reference name and price are the owner's choice in App Store Connect; the game shows whatever price comes back.

| Product id | Contents |
|---|---|
| com.berkdemirok.midnightsyndicate.starter_pack | cars bosfor_vali (Kumo), arden_ramjet (Hardline), arden_bruiser (Ironclad) |
| com.berkdemirok.midnightsyndicate.premium_car_collection | cars kestrel_marten (Falke RS), kestrel_gtr (Kante GT), noctra_azure (Windmere) |
| com.berkdemirok.midnightsyndicate.legendary_collection | cars kestrel_strike (Furore), kestrel_vanta (Lumessa), kestrel_apex (Cassira) |
| com.berkdemirok.midnightsyndicate.exclusive_paint_pack | 8 extra garage paint colours |
| com.berkdemirok.midnightsyndicate.vip_collection | VIP badge in the shop, 4 extra metallic paints |

No cash, no stat boost, no random reward, no ads, no server. Each car is also buyable in the game with earned cash, so the whole career
stays free (economy untouched; `test_iap` checks no cash grant and no randomness). Owning a pack car skips its cash price and rep gate only.

## Owner steps in App Store Connect (BLOCKED for the agent)

1. Agreements, Tax and Banking: accept the Paid Applications agreement and fill bank and tax data (needed before any paid product works).
2. App record `com.berkdemirok.midnightsyndicate` must exist (already needed for TestFlight).
3. Monetization > In-App Purchases > create five Non-Consumable products with the exact ids above, a reference name, a price tier, a
   display name and description per language (TR, EN), and a review screenshot of the shop (take it from a sandbox build).
4. Attach the products to the app version at submission (first IAPs must be submitted together with a build).
5. Users and Access > Sandbox > Test Accounts: create a sandbox Apple ID (a fresh e-mail that is not a real Apple ID).
6. Update the store text that now says "no in-app purchases": `docs/store/APP_STORE_METADATA.md`, `PRIVACY.md`, `SUPPORT.md`,
   `AGE_RATING.md` (answer the IAP question as Yes; no loot box). Re-answer the App Privacy label (purchase history stays with Apple, the game
   collects nothing). Not edited here: those files belong to the release lane.
7. Terms link: the shop uses Apple's standard EULA (https://www.apple.com/legal/internet-services/itunes/dev/stdeula/). Keep it, or publish own
   terms and change `TERMS_URL` in `store_menu.gd`.

## Build and device test (BLOCKED: needs the owner, a Mac runner and an iPhone)

1. Owner pushes an `ios-check-N` tag on this branch's commit (the agent did not push any tag). Watch the step "Build the StoreKit plugin".
   Pass = `ls -R game/ios/plugins` lists `inappstore.gdip`, `inappstore.release.xcframework`, `inappstore.debug.xcframework`, and
   "InAppStore plugin is not in the exported Xcode project" does not appear.
2. Then `ios-release-N` for TestFlight, install on a real iPhone.
3. On the phone: Settings > App Store > Sandbox Account: sign in with the sandbox tester.
4. Open the game: main menu shows STORE. Open it.
   - Pass: five cards with prices in the sandbox storefront's currency (not "..."). If it stays on loading or shows the error with RETRY, the
     products are not "Ready to Submit" yet or the Paid Apps agreement is missing.
5. Buy starter_pack: purchase sheet shows [Environment: Sandbox]. Confirm. Pass: "Thank you", card turns OWNED, Garage shows the three cars.
6. Cancel flow: start another purchase, close the sheet. Pass: "Purchase cancelled", still BUY.
7. Kill the app right after confirming a purchase (before the thank-you), reopen. Pass: product owned after start (transaction replays).
8. Ask to Buy: sandbox does not simulate it; test with a Family Sharing child account if wanted. Pass: "waiting for approval", unlocks later by itself.
9. Paint pack or VIP: Garage > PAINT shows the extra swatches; VIP shows the star badge in the shop header.
10. Delete the app, reinstall, open STORE > RESTORE PURCHASES. Pass: "N purchase(s) restored", cars and paints back.
11. Airplane mode, open STORE: error text and RETRY, no crash. Restore button does nothing harmful.
12. Switch language TR/EN in Settings: shop texts follow.
13. Confirm in the Xcode device log that no "mock store" line appears; the mock cannot exist in a release export.

## Dev test on desktop (works now)

`godot --path game -- --iap-mock` (debug build): STORE button appears, mock store with fake "MOCK n.99" prices.
Tests: `godot --headless --audio-driver Dummy --fixed-fps 60 --path game -s res://tests/run_tests.gd -- --only=test_iap` (11 tests).
Screens: `--capture=ui_store`, results in `evidence/screens/ui_store/*.jpg`.

## Known limits

- StoreKit 1 (SKPaymentQueue) through the upstream plugin, not StoreKit 2. It works on current iOS; Apple has marked it deprecated since iOS 18.
  Receipt validation is not done: no server, on-device trust only (owner decision from the audit: no server). A jailbroken device can fake events.
- No timeout on a purchase or product request: if the plugin never answers, the card stays WORKING until the shop is reopened.
- Phone layout: header and footer leave room for about two product cards at a time; the list scrolls.
- Paid cars skip the rep gate by design; the legendary pack puts supercars in the garage at the start of a career.
