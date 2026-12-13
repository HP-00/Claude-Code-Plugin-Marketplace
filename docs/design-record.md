# HP-00 Plugins — design record

The one record of the site redesign done in Paper. It is updated at each lock, in a docs-only draft PR. Keep it under about 30 KB.

Last updated: 2026-12-13 16:14 UTC, at the stop 0 lock (end of canvas session 1).

## Resume here

- **Stop:** 0 · Seed and references is **locked**. Session 2 starts at stop 1.
- **Handoff:** the board "Handoff · session 1" on the page "0 · Handoffs" in "Plugins · 1 · Work".
- **Next step:** stop 1 · Direction. Post a brief for each of the three home options (mood, palette, type, direction). Then draw them at 1440, in dark, on the page "1 · Direction".
- **Review page:** the private claude.ai artifact "HP-00 Plugins · design review". Find it by title in the artifact list. The newest round goes at the top, as a new version.
- **Paper:** the folder "HP-00 Plugins · design files" in "Projects". Find files by name. Never open an OpenHarbour file.
- **Session rule:** one session runs the stops. Start a fresh session at a stop boundary, or at about 500k tokens. Hand off with the artboard "Handoff · session N" and a start prompt in chat.

## Founder rulings

Decided by the founder on 2026-12-13.

1. Round 1 shows three home options: **A** is evolved mono (inside `minimal-mono-design`), **B** is a new identity, **C** is a wild card. The founder picks after seeing them.
2. If the pick leaves mono, `minimal-mono-design` gets a v2.0.0 that matches the new site, in a later PR. Not canvas-session work.
3. Wordmark only: "HP-00 / Plugins". No symbol and no logo stop.
4. Dark leads. Light comes at stop 4.
5. One session at a time runs the stops. Start a fresh session at a stop boundary, or at about 500k tokens of used context. Hand off with a Paper artboard and the next start prompt in chat.
6. One small record: `docs/design-record.md`, at most about 30 KB, updated at each lock in a docs-only draft PR.
7. The code session reads Paper live (`get_computed_styles`, `get_jsx` with `includeNodeIds: false`). It commits the tokens and the reference PNGs in the same PR. There is no separate export PR.
8. The founder reviews on one private claude.ai page only, and gives feedback in chat or as pinned comments on that page.
9. Rounds: a full-page round has 3 options, one of them a wild card. A component round has 4 to 6 options, labelled A, B, C. Each option gets one line. The agent recommends one; the founder replies with a letter. A refinement changes one thing per variant. Big moves first, then the parts. No limit on rounds.
10. Widths: draw at 1440 first and at 390 last. Check 1280 and 1920 only if the layout stops being a fixed column.
11. States: a long plugin name, a long description, a plugin with no README, the copy-success state of the install box, and keyboard focus.
12. Paper: the folder "HP-00 Plugins · design files" holds three files (see the Paper map). Never open an OpenHarbour file.
13. Words: the agent may draft new words; the founder approves each line. Mark each new section NEW, at most 2 on each page. No generated images unless the direction needs them, and ask first.
14. Draft PRs only. The founder merges. Never merge, approve, or turn on auto-merge.

New rulings are numbered on from 15, with the founder's words quoted.

15. **References come in chat.** The founder sends links or images in chat, and the agent places them on the page "References". Founder: "1b". (2026-12-13)
16. **The home options may show each plugin's description and version**, taken from the data. These are not new words. Founder: "2a". (2026-12-13)
17. **The two bugs are fixed now, in a separate cloud session.** The README list markers and the install command cut off at 390. The agent starts that session; it opens a draft PR; the founder merges it; the agent does not watch it. Founder: "3b open as a separate cloud session you initiate, you create the session opus 5.5. Extra high it will open a pr and I will merge it myself you don't need to watch that session". (2026-12-13)
18. **No Paper IDs or private links in this record.** The repo is public; sessions find things by name. Founder: "4a". (2026-12-13)
19. **References reach Paper through a throwaway public branch**, deleted after Paper copies the pictures. Founder: "A". (2026-12-13)

## Agent decisions I saw

Decisions the agent made without a ruling. Each was shown to the founder in a stop summary. The founder can overturn any of them.

1. **Seed source of truth.** The seed boards follow the live site at `https://huzayfah.here.now/plugins/` (measured in the browser at 1440 and 390), with the repo source as the reference for structure. Sizes keep the site's real values (root 14.5px, so 0.8125rem = 11.78px).
2. **"First README section"** of the plugin page means the README's opening section: the H1, two paragraphs and the five-step list, stopping before "Features".
3. **Inline code in README text** is drawn as word-by-word flowing text with chip boxes, because Paper text cannot hold a background on part of a line. It wraps the same as the browser at 1440 and 390.
4. **The 390 boards have no phone status bar.** They show the web page only, the same as the screenshots.
5. **The review page** uses a neutral white (and night) wall with one yellow "Under review" mark, so it does not compete with the designs. Screenshots are WebP copies of the PNGs.
6. **No Paper IDs or private links in this file.** The repo is public, so this record names files, pages and artboards only. A new session finds them by name. Confirmed by ruling 18.

## Paper map

Folder **"HP-00 Plugins · design files"**, inside "Projects". Open only these three files (Paper allows remote tools in 4 files at a time).

| File | Page | What is on it |
|------|------|---------------|
| Plugins · 0 · Seed and references | Seed | The site as it is today, in dark, rebuilt from the source: `Home · Seed · 1440 · dark`, `Plugin · Seed · 1440 · dark`, `Home · Seed · 390 · dark`, `Plugin · Seed · 390 · dark`. One row, left to right. |
| | References | 4 boards in one row: `Ref · Exa · 430 · light`, `Ref · Cognition · 430 · light`, `Ref · Cursor · 430 · dark`, `Ref · Factory · 430 · light`. 11 phone screenshots, sent by the founder, with one line on each site. |
| Plugins · 1 · Work | 0 · Handoffs | `Handoff · session 1`. One board per session. |
| | 1 · Direction | Empty. Stop 1. |
| | 2 · Home | Empty. Stop 2. |
| | 3 · Plugin page | Empty. Stop 3. |
| | 4 · System | Empty. Stop 4. |
| Plugins · 2 · Final | (one page) | Stays empty until the founder signs off. |

Artboard names follow `page · option · width · theme`, for example `Home · B2 · 1440 · dark`. One row on the canvas for each round.

### The site today, in numbers

- Astro 6, Tailwind 4, static. Base path `/plugins`. Two page types: home (`src/pages/index.astro`) and plugin (`src/pages/[plugin].astro`).
- Geist Mono 400/500/600, root font size 14.5px, line height 1.6. One 640px column with 1.5rem side padding (596.5px of content).
- Tokens (dark / light): bg `#000000` / `#FFFFFF`, surface `#0B0B0C` / `#F7F7F8`, border `#1A1A1C` / `#E4E4E7`, border-hi `#2A2A2D` / `#D4D4D8`, text `#F4F4F5` / `#0A0A0B`, muted `#8A8A91` / `#71717A`, dim `#5A5A60` / `#A8A8B0`.
- Theme follows the system by default; a stored choice overrides it.
- Live page heights: home is 900 at 1440 (content ends near 475) and 844 at 390. The security-gate page is 8,720 at 1440 and 11,259 at 390.

## What the references say

- **Exa:** one cobalt field, serif headlines, small mono labels, a dotted grid behind the product, one green highlight.
- **Cognition:** pale grey ground, sans headline over serif body text, black and outlined buttons, hairline frames.
- **Cursor:** warm near-black ground, plain sans, the product shown as a working window over a painting.
- **Factory:** off-white ground, big sans headlines, small mono labels, hairline cards, real product UI and a photographed object, one orange dot.
- **Common thread:** mono becomes the accent (labels, code, numbers), not the whole voice. A bigger display face carries the headlines. The product, shown working, is the picture. One colour moment. Three of the four lead in light; dark still leads here (ruling 4).

## Open items

1. **README lists show no markers.** Tailwind's preflight sets `list-style: none`, and `.prose-md ol` does not set it back (bullet lists look the same). Seen on the security-gate page. Handed to a separate fix session on 2026-12-13 (ruling 17). It opens its own draft PR, which may also patch `minimal-mono-design` if the skill has the same bug.
2. **The first install command is cut off at 390.** It scrolls sideways with a hidden scrollbar, so the end of the command is not visible. Same fix session as item 1.
3. **`minimal-mono-design` v2.0.0** if the round 1 pick leaves mono (ruling 2). A later PR, not canvas work.
4. **The unused `Eyebrow` component** (`src/components/Eyebrow.astro`) has no styles in `global.css`. Keep or remove in the code session.
5. **Delete the throwaway branch** `claude/tmp-references-1797178311` on GitHub (ruling 19). The session proxy refuses branch deletes. Paper holds its own copies, so nothing breaks.
