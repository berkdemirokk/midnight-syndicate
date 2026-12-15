# In-app purchase audit (2026-11-30, branch agent/release-qa, base f4ca1a6d)

Verdict: the game has NO real-money purchase support. No StoreKit, no product ids, no prices, no restore, no transaction verification. This is intended: 1.0 ships with no IAP.

## What was searched
Whole repo (game/, docs/, tools/, workflows) for: StoreKit, InAppStore, IAP, in-app, purchase, restore, receipt, product id.

## Findings
- GDScript: zero references to the Godot `InAppStore` singleton, `request_product_info`, `restore_purchases`, or any StoreKit plugin. No plugin folder (`game/addons` does not exist); `game/export_presets.cfg` lists no plugins and no IAP capability.
- Every "purchase" in the code is an in-game cash transaction (cars and upgrades in the garage, `game/ui/garage/garage_hud.gd` confirm dialog, i18n key `garage.confirm_title` "CONFIRM PURCHASE"). Cash is earned by racing. There is no way to buy cash, cars, upgrades or boosts with real money, no premium currency, no energy or timer gate.
- No product ids exist in code. The only ids are a sketch in `docs/release/IOS_EXPORT_NOTES.md` section 5 (cosmetic packs, post-1.0, not implemented).
- No prices: no price strings, no `priceLocale`, no store UI.
- No restore button in Settings (not needed with zero products, but App Review requires one the day any non-consumable product is added).
- No transaction verification: nothing to verify. No server exists; entitlement would be on-device only.
- Store copy is consistent with this: `docs/store/APP_STORE_METADATA.md` ("In-app purchases: none for 1.0"), `docs/store/PRIVACY.md`, `docs/store/SUPPORT.md`, `docs/store/AGE_RATING.md` all say no IAP.
- Multiplayer: `game/net/net_config.gd:8` `const ENABLED: bool = false`; online code runs only with `--experimental-online` on the command line (line 65), which a store build cannot pass. Verified by reading the file; no multiplayer test run in this lane.

## If IAP is ever added (not built, not planned for 1.0; RELEASE_CHECKLIST steps 33-35)
Owner decision first. Then, in order: verify `InAppStore` exists and works on Godot 4.7.2 iOS (unverified), add products in App Store Connect, add a visible Restore Purchases button, validate transactions on device, disclose odds for any paid random item, re-answer the App Privacy label, update the store text that now says "no in-app purchases", add the sandbox testers. Needs a Mac and a real device for the StoreKit test.

Not done and not claimed: no sandbox purchase, no StoreKit run, no paid-server system built (as instructed).

## Update 2026-12-01 (branch agent/monetization, not merged into the release candidate)

The statements above describe the release candidate. This branch adds real-money purchases: five non-consumable cosmetic or time-saver
products, a Restore Purchases button, StoreKit through the godot-ios-plugins `InAppStore` plugin built in CI, a debug-only mock store, and
entitlements in the save. Details, product ids, owner steps and the device test: `docs/release/STOREKIT_SANDBOX_TEST.md`.
Merging it means updating `docs/store/*` ("no in-app purchases") and re-answering the App Privacy and age rating questions.
Not verified: the plugin build against Godot 4.7.2 (CI only), any StoreKit call, any sandbox purchase.

## Update 2026-12-01 (fix stage, lane E)

- Pack cars keep the rep gate: `IAPService.reapply_entitlements()` grants a pack car only when the career rep is at or above the catalog
  `rep` of that car, and runs again whenever the profile changes. Until then the car is owned but locked (`IAPService.locked_cars()`).
  Nobody starts with a supercar; the legendary pack opens at rep 1000 / 1200 / 1600. Test: `test_pack_cars_keep_the_rep_gate`.
- Store copy, App Privacy and age rating notes in `docs/store/*` and `docs/release/*` now describe the five products. The owner must
  re-answer both forms in App Store Connect and create the products there: BLOCKED(owner), BLOCKERS.md B24.
- The mock store is debug-only: `pick()` and `use_backend()` refuse it in a release build, no export preset passes `--iap-mock`
  (`test_mock_disabled_in_release`, `test_mock_is_debug_only_in_files`).
- Plugin build proof: workflow `build-iap-plugin.yml` (macOS, no secrets, no signing). See PROGRESS.md for the latest run.
- Known limit: the plugin uses StoreKit 1 (deprecated by Apple) with no receipt validation; a jailbroken device could fake an entitlement.
  Acceptable for an offline game whose products are cosmetic or reservations; a StoreKit 2 bridge is a later option.

Plugin build proof (workflow `build-iap-plugin.yml`, run https://github.com/berkdemirokk/midnight-syndicate/actions/runs/46627460215, SHA 2d3b60ab):
the InAppStore plugin compiles for device and simulator against the Godot 4.7.2 headers with the patch applied, and Godot 4.7.2 (macOS editor)
loads the .gdip and puts InAppStore into the exported Xcode project. Still unproven: signing, a StoreKit call, a sandbox purchase (device, owner).
Finding from the first export try: Godot refuses an iOS export with an empty Team ID (build-ios.yml already fills it from the secret). The macOS import of the project takes about 26 minutes.

## Update 2026-12-15 (owner: "para kazanmalıyız unutma fiyatlandırma koymalıyız")

The shop is part of 1.0. `PURCHASES_ENABLED` is true (4b4b25124), the packs hold nine cars that are all faster than the
240 km/h starter, and they go to the garage at once: the reputation gate of the 2026-12-01 fix stage is gone. Every tag
build contains the StoreKit plugin. Five product drafts exist in App Store Connect; prices wait for the owner.
Still true: StoreKit 1, no receipt validation, no purchase on a device yet (NOT RUN).
