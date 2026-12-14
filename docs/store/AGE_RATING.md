# Age rating: suggested questionnaire answers

Status: ANSWERED in App Store Connect on 2026-12-14, on the owner's order to complete the store page, with the answers below. Result: 13+ in 172 countries and regions, A14 in Brazil, 12+ in Korea (and 16+ in Vietnam, where the game is not offered). The owner can change any answer until the version is submitted.

## Basis for the answers

- Arcade street racing with fictional 3D cars. Violence is limited to car collisions: cars hit each other and walls and take visible damage. No people are shown being hurt, no blood, no weapons.
- Police pursuits ARE in 1.0, as a basic mode (main menu POLICE PURSUIT and career pursuit events, game/race/events.gd, game/race/pursuit/): fictional police cars chase the player; the player either escapes or is busted, and a bust ends the race with no reward. Some events ask the player to survive for a set time. No weapons, no injury, no people shown hurt (docs/release/G2_APP_STORE_CONNECT_SHEET.md section 3). The age answers assume only this basic mode; if heat levels, roadblocks or other police units are added, answer again.
- Fictional content only: fictional Istanbul-inspired districts, invented car makers and models. No real brands, licensed music or real people.
- Single player, offline, no accounts, no chat, no user-generated content, no web access, no ads, no random rewards. No in-app purchases. Owner decision 2026-12-07 ("Ücretsiz, buton kalksın"): 1.0 is free with no in-app purchases; the store button is removed from all builds. IAP may return in a later version; then this text, the App Privacy label and the age rating are answered again.
- Races pay cash and reputation for finishing. Cash is spent on cars in the garage. Nothing is sold for real money.

## Suggested answers

| Question (wording may differ) | Suggested answer | Reason |
|---|---|---|
| Cartoon or fantasy violence | None | The collisions are not cartoon or fantasy violence in the sense of stylised creatures or slapstick. Owner may choose Infrequent or mild if the collisions read as cartoonish. |
| Realistic violence | Infrequent or mild | Car crashes look realistic in 3D. Conservative answer. Nobody is shown injured. |
| Prolonged graphic or sadistic realistic violence | None | No gore or injuries. |
| Sexual content or nudity | None | No such content. |
| Profanity or crude humour | None | No spoken dialogue or crude text is in the build as far as the design document and i18n strings show. Owner confirms once voice work is checked. |
| Horror or fear themes | None | No horror content. Night setting is atmosphere only. |
| Medical or treatment information | None | None. |
| Alcohol, tobacco or drug use or references | None | The game shows no alcohol, tobacco or drugs (owner, 2026-12-15). Four shop signs that read "MEYHANE" (a tavern) became restaurant signs on 2026-12-15. App Store Connect still says "Infrequent or mild" because build 54 carries the old signs: change the answer together with the next build. |
| Mature or suggestive themes | None | None. |
| Simulated gambling | None | No betting or chance-based wagers. |
| Real gambling | None | No real-money wagering. |
| Contests | None | None. |
| Unrestricted web access | No | No web view or browser inside the game. The only links (support and privacy pages, rate the app) open in the system browser. Network code exists but is switched off (see PRIVACY.md section 1). |
| User-generated content | No | No sharing, uploads or community content. |
| Messaging or chat | No | None. |
| Advertising | No | No ads in the app. |
| In-app purchases | No | Free 1.0, owner decision 2026-12-07. |
| Loot boxes or random paid rewards | No | Nothing paid is random. |
| Health or wellness topics | None | None. |
| Parental controls or age assurance questions | Answer as the form requires | Not a content question for this build. Owner decides. |

## Expected result

- If every question is answered None, the expected tier is 4+ (from memory, unverified).
- If the realistic violence question is answered "Infrequent or mild" as suggested above, the expected tier is higher, likely 13+ (from memory, unverified).
- The tier App Store Connect shows after the questionnaire is the only result that counts: 13+, answered 2026-12-14.

## Before answering

- Owner confirms there is no voice line, spoken word or user text that would change the profanity answer.
- Owner confirms there is no ad SDK, no network code and no store button in the exported build.
- Owner confirms the final list of features in the build, because the answers assume the 1.0 feature list only.
