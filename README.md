# OrbitPILE

A playful, neurodivergent-affirming iOS companion app for [BookOrbit](https://github.com/bookorbit/bookorbit) dedicated to the **CAWPILE** book rating method.

Rating books on a vague 1–5 star scale can trigger instant decision paralysis. OrbitPILE breaks it down into seven calm, tactile, one-question-at-a-time steps—with plain-language guides, reassurance on what *not* to overthink, an optional 3-band **"Narrow it down"** helper, and live concrete examples for every single score from 1 to 10.

---

## Features

- **Gestural-First CAWPILE Studio** — Scrub across 1–10 tactile rubber-stamp tiles with haptic detents (or tap any number directly, or use VoiceOver adjustable actions) while reading real examples for every integer.
- **Decision-Paralysis Helper ("Narrow it down")** — Pick a rough vibe band first (`1–4` / `5–7` / `8–10`) with category-specific copy, then fine-tune with a slide.
- **Fiction & Non-Fiction Variants** — Matches BookOrbit's native CAWPILE schema and official labels:
  - **Fiction:** Characters, Atmosphere, Writing, Plot, Intrigue, Logic, Enjoyment
  - **Non-fiction:** Credibility, Authenticity, Writing, Personal impact, Intrigue, Logic, Enjoyment
- **Direct BookOrbit Sync** — Connects directly to a self-hosted BookOrbit server using either a **Read & Write API Key** (`X-API-Key`) or **Username & Password** login. Credentials stay in the iOS Keychain.
- **Zero-Guilt Pause & Resume** — Save partial drafts locally at any letter and pick up right where you left off.
- **Browse & Re-Rate History** — Filter finished reads (`All`, `CAWPILE`, `Unrated`, `Stars`), upgrade legacy stars-only ratings to CAWPILE, inspect 7-letter breakdowns, re-rate anytime, or remove a breakdown while keeping stars.
- **Interactive Demo Library** — Try the entire rating experience immediately with sample finished reads (clearly labeled as Demo Library) before plugging in your live server.
- **Accessibility First** — Built with native iOS SwiftUI, Dynamic Type across all text styles, 44×44pt minimum tap targets, VoiceOver labels & adjustable actions, Reduce Motion support, and Light/Dark Mode.

## CAWPILE Math (Exact BookOrbit Compatibility)

OrbitPILE matches BookOrbit's native formula (`packages/types/src/cawpile.ts`):

- Seven whole integers from `1` to `10`
- **CAWPILE Score:** `round(sum * 10 / 7) / 10` (one decimal place, e.g., `8.4`, or `10`)
- **Derived Stars:** `floor((tenths + 5) / 10) / 2` (`0.5` to `5.0` stars, no zero-star result)

## Connecting to BookOrbit

1. Open the **Server** tab in OrbitPILE.
2. Enter your BookOrbit URL (e.g., `https://books.example.com` or local LAN address like `http://192.168.1.20:3000`).
3. Choose **API Key** (recommended) or **Username & Password**:
   - When generating an API key inside BookOrbit, grant **Read & Write** access so OrbitPILE can call `PUT /api/v1/reading-history/:attemptId/cawpile` (with fallback to `PUT /api/v1/books/:bookId/cawpile`).
4. Tap **Test & Connect**. OrbitPILE checks `GET /api/v1/app-info` to confirm `cawpile-ratings` support.

## Building & Running

Requires **Xcode 16+** (iOS 17+ deployment target) and [XcodeGen](https://github.com/yonaskolb/XcodeGen). Zero third-party runtime dependencies.

```bash
xcodegen generate
open OrbitPILE.xcodeproj
```

Or run the unit tests from the command line:

```bash
xcodebuild test \
  -project OrbitPILE.xcodeproj \
  -scheme OrbitPILE \
  -destination 'platform=iOS Simulator,name=iPhone 16 Pro'
```

## License

MIT
