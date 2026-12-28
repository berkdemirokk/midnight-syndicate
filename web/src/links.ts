/** Addresses the game links to. The two pages live in `docs/pages/` and are published on the project's GitHub Pages
 *  (docs/release/G2_APP_STORE_CONNECT_SHEET.md). An empty address hides its link, so a page that is not up never shows a dead link.
 *  Links open in Safari (ios/App.swift sends every https link there). */
export const LINKS = {
  privacy: 'https://berkdemirokk.github.io/midnight-syndicate/privacy.html',
  support: 'https://berkdemirokk.github.io/midnight-syndicate/support.html',
} as const;
/** Only a plain https address counts. */
export const shown = (u: string): boolean => /^https:\/\/[^/\s]+\/\S*$/.test(u);
