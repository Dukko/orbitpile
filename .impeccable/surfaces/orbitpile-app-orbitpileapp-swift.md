---
version: 1
slug: "orbitpile-app-orbitpileapp-swift"
primary_target: "OrbitPILE/App/OrbitPILEApp.swift"
related_targets: []
---

# Surface Brief: OrbitPILE iOS App

- **Scope:** Root SwiftUI app shell (`To Rate`, `History`, `Server`) and full-screen `Rating Studio`
- **Mode:** Operate (native iOS HIG)
- **Audience:** Readers on self-hosted BookOrbit who want a calm, playful, neurodivergent-affirming CAWPILE rating flow without decision paralysis
- **Primary job:** Pull recently finished unrated books (and rated books for re-rating) from BookOrbit or Demo Library, guide the user step by step through all 7 CAWPILE letters with concrete examples and haptic scrubbing, and save native CAWPILE scores back to BookOrbit
- **Constraints:** Native iOS 17+, SwiftUI, Dynamic Type, 44×44pt minimum tap targets, Light & Dark Mode, Reduce Motion fallback, zero third-party runtime dependencies

## Direction contract

- **THESIS:** OrbitPILE treats book rating like stamping a cheerful two-color risograph zine—replacing the sterile spreadsheet wall and vague 5-star guesswork with seven distinct tactile stamp steps (`C A W P I L E`), one calm question at a time.
- **OWN-WORLD:** Overprint cobalt (`#1F4E8C` light / `#7CA6E8` dark) and coral-vermilion (`#E0523E` light / `#F07562` dark) inks on warm newsprint (`#F6F1E7`) and indigo-night slate (`#131A29`), paired with crisp ink-bordered cards (`1.5–2pt` cobalt edge), a subtle solid offset shadow on the single hero card, strict tabular numerals (`monospacedDigit()`), and solid stamped `C A W P I L E` letter tiles.
- **STORY:** A reader opens `To Rate`, sees their paused draft or most recently finished unrated book immediately with its stamp progress, taps into `Rating Studio`, optionally narrows a letter via the 3-band vibe funnel (`1–4` / `5–7` / `8–10`), glides their finger across the tactile 1–10 ink-level track while reading concrete per-number examples, pauses safely anytime, or reveals the live CAWPILE average + derived BookOrbit stars and stamps it straight to BookOrbit.
- **FIRST VIEWPORT:** Native `NavigationStack` large-title `To Rate` screen with Live/Demo status pill in the trailing bar, a single featured offset-shadow hero card showing book cover, title, finish date, 7-letter stamp rail, and primary coral action button, followed by crisp bordered queue cards for remaining finished and stars-only books above a native 3-tab `TabView` (`To Rate`, `History`, `Server`).
- **FORM:** Zine Stamp (user-selected pick card from direction hand; grounded candidate #1 / IMPECCABLE'S PICK), `seed:a64bf3192ffd30e3`.
- **FINISH:** "unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance"
