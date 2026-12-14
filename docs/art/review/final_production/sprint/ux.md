# Lane q-ux: function and readability on a phone (2026-12-14)

What a player sees now
- Career, police and records lists follow a finger drag that starts on a row (UX-02). Before, the rows ate the touch and
  only the 12 px scroll bar moved the list. A tap still selects; a career card is now picked on release (keyboard and pad
  focus still pick at once).
- Police radar starts right of the Dynamic Island (UX-03) instead of half under it.
- Pause menu: RESTART and QUIT TO MENU turn into a red question for 3 s ("RESTART? TAP AGAIN"), the second press acts. The career opens on the card that carries NEXT (UX-09).
- Police mode (UX-11): hint in the game's face under the heat segments (was in the fallback face over the exhaust
  flames), heat segments clear of the gauge captions, ESCAPED / SURVIVED banners all capitals, easiest run preselected,
  one line on how to escape in the empty panel.
- Locked career cards (UX-07): "NEEDS 1 STAR" / "NEEDS n REP" in red at the card size, not the sentence at 60 %. Names shrink
  to the 11 pt floor before they would be cut, the info line is set at 30 px (was 24), about 60 long names shortened
  (reverse prefix Ters: / Rev. / Inv.; survive runs "Harbour: survive"; es/ca time trials "Contrarreloj ..."/"Contrarellotge ...").
- Wording (UX-10): Turkish time trial is "Zaman Turu" everywhere; REP and cash use one number format (tr: 1.339 and 262.232).
Tests (headless): test_ui_touch_scroll (new: touch + emulated mouse drag scrolls and selects nothing, tap selects; fails
without the fix), test_pursuit_hud_layout (new, notch), test_pause_confirm (new), test_career_row_text (new, 4 languages,
1334x750 and 2556x1179, fresh and played profile), test_ui_wording (new), plus test_events, test_career2, test_pursuit_menu,
test_pursuit_text_fit, test_ui_fit and the other career, pause, pursuit and HUD tests. All green.
Pinned values changed on purpose: test_events (career opens on neon_strip_circuit, was ortakoy_night), test_career2 (reverse
names start with "Ters: " / "Rev. ", were "Ters Yon" / "Reverse"). Same strictness.
GPU: ui_audit tr and es at 1334x750 and 2556x1179, feel_frames pursuit_harbour_chase (3 runs). Sheet: ux_before_after.jpg.
Outside the owned files (small, needed): ui/hud/race_hud.gd group_int/money (3 lines, number format); event_select.gd also
lost follow_focus (a press focus-scroll cancelled the drag; select() already scrolls the card into view).
Still weak / not done
- Garage car strip (garage_hud.gd:677-700) has the same drag fault: lane garage owns it, not touched.
- UX-07 remainder: main menu race info line and map labels (main_menu.gd, district_map.gd) not mine; ui_audit on the pause
  question and the radar with a notch was not captured (covered by tests only).
- UX-09: RECORDS button on phones not added. UX-10: race HUD track name not translated; red vs lime rule open.
- "Rev." / "Inv." are terse. The police list still starts with the hardest run (only the preselection changed).
