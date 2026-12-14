# Lane ui: race HUD, touch buttons, main menu (2026-12-14)

Sheet: `ui_before_after.jpg`. All frames are real captures on the desktop PC (RTX 5060 Ti), none from an iPhone.

What changed for the player
- Touch: steer and brake are slanted dark plates, nitro, drift, pause and camera are discs, all with drawn icons.
  Held buttons turn lime, the held brake red. The nitro disc fills as a lime ring and lights up whole when full.
- HUD: broad nitro bar under the rev bar, standings on a dark band with the player's row in lime, dark backing behind
  the lap strip and position. The track caption leaves after 12 s of racing.
- Main menu: the car is about 11 percent wider on 1334x750 and 2556x1179 (measured in the frames), not cropped. The next
  race has a larger name on one line, the version sits under PLAY.
- Career: whole Turkish race names, reward and stars before the table, police goal at the top.
- City screen: ENTER was an unstyled grey button because the screen never had the game's theme. It is lime now.

Not changed: touch zones, hit areas, multi-touch, layout options, safe area, navigation, saves, prices.

Cost: HUD stays within its tested budget of 16 draws. Bogaz day 164 draws before (desktop HUD) and 166 after (phone HUD
with touch). No new light, screen copy, full-screen pass or texture.

Read the sheet with care
- The two old race frames show the desktop HUD without touch buttons; the like-for-like touch pair is the 1334x750 one.
- In the race frames the capture drives the car itself, so the nitro button shows full whatever the bar says.
- The Yildirim "after" was taken before the 12 s caption rule and the softer top-left backing.

Still weak: long Spanish and Catalan race names still end in an ellipsis in the career list; lock reasons there are small;
settings tabs and the loading bar are still red; frame rate and thumb reach were not tried on an iPhone.
