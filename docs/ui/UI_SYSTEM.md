# STREET EMPIRE UI system (2026-12-08)

One system for every menu screen and the race HUD. It replaces the size and motion choices scattered through
`docs/design/UI_STYLE.md`; the brand palette and fonts in that file and in `docs/brand/BRAND_GUIDELINES.md` stay.
Tokens live in `game/ui/theme/ms_theme.gd` (`MSTheme`); `game/tests/test_ui_system.gd` checks them.

Written after the audit `docs/ui/UI_AUDIT_2026-12-08.md`. The audit found a flat type scale, three button styles,
BACK in five places and no hero on the most-seen screens. This document fixes the rules; the rebuilds apply them.

## Principles

1. **One subject per screen.** The main menu is about your car, results about your finish, the garage about the part
   you are changing. That subject gets the biggest type or the biggest image; everything else is quieter.
2. **One primary action per screen.** Solid racing red, bottom-right thumb zone. Everything else is secondary or ghost.
3. **Few elements.** If a screen needs more than about seven tappable things, it pages or groups them.
4. **Type does the hierarchy, not boxes.** Size and weight separate levels. No card inside a card.
5. **Motion confirms, never decorates.** One authored entrance per screen, short, exponential ease-out.

## Canvas and units

- Base canvas 1920x1080, stretch `canvas_items`, aspect `expand`. A 2556x1179 iPhone landscape screen shows about
  2341x1080 canvas px; 1 pt is about 2.75 canvas px.
- All sizes below are base px. `MSTheme.px(v)` multiplies by 1.5 on a phone (`MSTheme.phone`), and
  `MSTheme.font_px()` never lets phone text drop under 30 px (11 pt).

## Type scale

| Token | Base px | Phone px | Phone pt | Face (`MSTheme.font`) | Use |
|---|---|---|---|---|---|
| `TYPE_HERO` | 118 | 177 | 64 | `display` / `slant` | The one number a screen is about: finish position, speed |
| `TYPE_DISPLAY` | 64 | 96 | 35 | `slant` | Screen title, car name on the hero |
| `TYPE_TITLE` | 40 | 60 | 22 | `display` | Card and section titles |
| `TYPE_HEADING` | 30 | 45 | 16 | `bold` / `digits` | Stat values, phone button labels |
| `TYPE_BODY` | 24 | 36 | 13 | `body` | Running text |
| `TYPE_LABEL` | 20 | 30 | 11 | `tracked` | Caps captions above values |

Rules:
- Each step is at least 1.18x the next (the test checks it), so levels read apart at arm's length.
- Capitals only for labels and buttons. Titles and car names stay in the case they are written in.
- Numbers that change (money, times, positions) use `digits` (tabular figures) so they do not jitter while counting.
- Turkish runs 10 to 25 % longer than English. Every label that can clip gets `clip_text = false` and either room
  for the Turkish string or `autowrap`; captures check both languages.
- No label sits directly above a heading as a "kicker". A caption belongs under or beside its value.

## Spacing

8 px grid with a 4 px half step: `SP_XS` 4, `SP_S` 8, `SP_M` 16, `SP_L` 24, `SP_XL` 32, `SP_2XL` 48, `SP_3XL` 64
(all base px, scaled with `px()`).
- Inside a control: `SP_S` to `SP_M`. Between related items: `SP_M`. Between groups: `SP_XL`. Screen edge to
  content: `SP_2XL` plus the safe inset.

## Colour roles

The palette is unchanged; the roles are now fixed.

| Role | Token | Rule |
|---|---|---|
| Ground | `GRAPHITE` #101216 | Screen background behind 3D or scrims |
| Surface | `GRAPHITE_2` #181B21 at 90 % (`PANEL_BG`) | Cards and panels, one level only |
| Raised / hover | `GRAPHITE_3` #24272E | Hover, track of bars |
| Primary text | `PEARL` #F4F4F4 | Values, titles, button labels |
| Secondary text | `TITANIUM` #C4C8CE | Body, inactive tabs |
| Captions | `STEEL` #8E949D | Labels only, never values |
| Action | `RED` #F04432 | Primary button, progress, the selected item. Nothing decorative |
| Money and stars | `GOLD` #E9B856 | Currency figures and stars only |
| Gain | `GO` #55C78E | Owned, gained, personal best |
| Danger | `DANGER` #FF5440 | Redline, wrong way, busted |

Red marks at most one region per screen besides the primary button. Hairlines are `BORDER` (titanium 16 %), 1 px.

## Components

**Buttons** (all at least 44 pt tall on a phone: `MSTheme.button_h()` = 124 px):
- Primary (`theme_type_variation = "PrimaryButton"`): solid red, pearl `bold` label in caps. One per screen.
- Secondary (`Button`): graphite plate, hairline, titanium label.
- Ghost (`"GhostButton"`): no plate, titanium label. BACK and text links.
- Icon buttons: square, at least 124 px on a phone even when the drawn icon is smaller.
- Every button gets `MSTheme.press_feedback(b)`.

**BACK**: always a ghost button with a left chevron, top-left at the safe inset, same place on every screen.
Hardware/keyboard back (`ui_cancel`) does the same thing.

**Cards**: `MSTheme.box()` (chamfered) for featured cards, `MSTheme.card()` for rows. A card holds content, never
another card. Selected state is the red edge (`MSTheme.edged()`), 4 px.

**Stat block**: `TYPE_LABEL` caption in `STEEL` caps under a `TYPE_HEADING` value in `digits`. Upgrade levels read as
"3 / 5" plus a bar, never as pips alone.

## Layout zones (landscape phone)

- **Safe area**: `MSTheme.safe_insets()`; captures preview a notch and home bar with `MSTheme.safe_override`.
  Nothing tappable or readable inside the notch side or the bottom home bar strip.
- **Thumb zones**: bottom-left and bottom-right thirds. The primary action lives bottom-right. Navigation (BACK,
  tabs) lives at the top, where a resting thumb does not hit it by accident.
- **Hero**: menus put the 3D car or the big number in the centre-left two thirds; controls stack on the right.

## HUD zones

- Bottom-left and bottom-right belong to the driving thumbs (steer, throttle, brake, nitro). No readout there
  except the nitro ring, which sits on the nitro button.
- Speed: `TYPE_HERO` digits, bottom centre above the thumbs' reach, on `PLATE_BG`.
- Position: `TYPE_DISPLAY` digits top-left at the safe inset ("2/8").
- Lap and timer: `TYPE_HEADING` top-right.
- Minimap: top area, never bottom-left.
- All HUD text gets the 3 px outline (`HUD_OUTLINE_PX`) so it reads over bright signage.

## Motion

| Token | Value | Use |
|---|---|---|
| `MOTION_ENTER_S` | 0.22 s | Screen/panel entrance: fade plus `MOTION_SLIDE_PX` 24 px slide from the right |
| `MOTION_EXIT_S` | 0.14 s | Exit fade, faster than the entrance |
| `MOTION_STAGGER_S` | 0.04 s | Gap between list rows fading in |
| `MOTION_PRESS_S` | 0.06 s | Button dips to `PRESS_SCALE` 0.96 |
| `MOTION_RELEASE_S` | 0.14 s | Button springs back (back ease-out, the only overshoot) |
| `MOTION_COUNT_S` | 0.9 s | Reward count-up, expo ease-out |

Helpers: `MSTheme.enter(control, delay)`, `MSTheme.stagger(items, delay)`, `MSTheme.press_feedback(button)`,
`MSTheme.count_up(label, to, fmt)`. All use `Tween.TRANS_EXPO` + `EASE_OUT`.
- `enter()` slides only nodes that no container places; container children use `stagger()` (fade only).
- Settings `reduced_motion = "off"` keeps slides and press scale still; fades stay.
- One authored moment per screen: the results payoff (position slam, then the reward count-up), the garage car turn,
  the main menu car reveal. Nothing loops idle except the 3D scene itself.

## Checks for every rebuilt screen

1. Capture at 2556x1179 with `--phone-profile`, TR and EN, with a notch `safe_override`.
2. Every tappable thing is at least 124 canvas px (44 pt) on its short side.
3. No clipped text in either language.
4. One primary button, BACK top-left, no nested cards.
5. Tests: `test_ui_*`, `test_i18n*`, `test_flow_e2e`, `test_ui_system`.
