# Red team report: final RC (2026-12-12)

There were two independent, read-only audits by agents that wrote no code in this RC. The lead verified every P0/P1 claim before acting on it.

## Audit 1: career, economy, purchase, pursuit, save
| Claim | Verdict |
|---|---|
| Pre-v5 saves re-pay the conquest cash on every launch (`game_state.gd:787`) | **Rejected after verification.** Each load adds the grant once to the same raw disk value. It does not accumulate, and the first commit bumps the save to v5. The code comment "a load never changes the cash" is imprecise but harmless. |
| `_commit` ignores the `save_profile()` result: a failed write is silent | **Confirmed, fixed.** d7487498: `save_failed` signal, one throttled TR/EN/ES/CA notice, no rollback. Tests: `test_save_failure` (failure, silence on success, last good save kept, retry). |
| The pursuit escape pays mid-race | By design: the payout is the escape's end state. P2. |
| Replays pay every time | By design (economy_sim). Only the one-time rewards are guarded. P2. |
| `record_result` does not check unlock | Reachable only by editing the save. P2. |
| Free-race context never cleared (suspected) | Not reproduced. P2, documented. |
| Car buy, upgrades, paint/rims, busted path, results/back navigation, car ids | Checked clean. |

## Audit 2: licences, public repo, distribution, crash, softlock
| Sev | Finding | Outcome |
|---|---|---|
| P1→closed | 6 OFL-1.1 fonts (Anton, Manrope x3, Chakra Petch, Inter) were outside the "CC0 or CC BY 4.0" rule | **Owner decision 2026-12-12: the fonts stay.** CLAUDE.md now allows credited OFL-1.1 fonts (8da36709). |
| P1→rejected | "Turkish car names" (Kıvılcım, Serçe, Kartal…) | These are internal ids, kept by the owner rule. The displayed names are non-Turkish (Kumo, Hotaru D, Tidewater…). |
| P1→by rule | The bundle id `com.berkdemirok.midnightsyndicate` carries the old name | The owner rule keeps the bundle id. Builds 28 and earlier were uploaded with it. |
| P1→open, external | No tracked PrivacyInfo.xcprivacy | Godot 4.7's iOS export generates the manifest, and build 28 passed upload. Apple's processing e-mail is the final word, and the owner sees it. |
| P2 | Two non-shipped CC BY source files have no credit line | Not shipped; documented. |
| P2 | Local Windows paths (`C:\Users\berk\…`) in tracked docs and build summaries | Documented. Exposes a username, not a secret. |
| P2 | Actions pinned to major tags, not SHAs | Documented. |
| P2 | The check-run IPA artifact is public for 7 days | Unsigned, no key material. Documented. |
| P2 | Unguarded `get_node() as X` on required children in city_builder | Low; crashes only if the scene changes. |

**Clean:** asset validate (1779 records, 0 failing); no secret files or key patterns tracked; secrets only through `${{ secrets.X }}` and never echoed; no `pull_request_target`; no signing passwords in export_presets; versions 1.0 with the build number from the run number; no real car makes or brands; debug UI gated.

**Career softlock:** none found. Start cash 5000, first event open, later unlocks by stars or rep. career-bot CI is green on a9326ab2 (run 49000489573).
