# OrbitPILE

A native iOS companion app for [BookOrbit](https://github.com/bookorbit/bookorbit) built around the **CAWPILE** book rating method.

Picking a 1 to 5 star rating after finishing a book can feel weirdly hard. OrbitPILE breaks it into seven calm, step-by-step prompts with plain explanations, an optional 3-band **"Narrow it down"** helper, and a short example for every number from 1 to 10.

## Features

- **Gestural CAWPILE Studio:** Slide across 1 to 10 tiles with haptic detents (or tap numbers directly, or use VoiceOver adjustable actions) while seeing what each score feels like.
- **"Narrow it down" helper:** Start with a rough band (`1–4`, `5–7`, or `8–10`) before fine-tuning with a slide.
- **Fiction & Non-fiction variants:** Matches BookOrbit's native CAWPILE schema and official labels:
  - **Fiction:** Characters, Atmosphere, Writing, Plot, Intrigue, Logic, Enjoyment
  - **Non-fiction:** Credibility, Authenticity, Writing, Personal impact, Intrigue, Logic, Enjoyment
- **Direct BookOrbit sync:** Connects directly to a self-hosted BookOrbit server using either a **Read & Write API Key** (`X-API-Key`) or **Username & Password** login. Credentials stay in the iOS Keychain.
- **Pause & resume drafts:** Save partial ratings locally at any step and pick them up later.
- **History & re-rating:** Filter finished reads (`All`, `CAWPILE`, `Unrated`, `Stars`), upgrade stars-only ratings to CAWPILE, inspect 7-letter breakdowns, re-rate books, or remove a breakdown while keeping the star rating.
- **Demo Library:** Try the full flow right away with sample finished reads before connecting your server.
- **Accessibility:** Native SwiftUI, Dynamic Type across all text styles, 44x44pt minimum tap targets, VoiceOver labels and adjustable actions, Reduce Motion support, and Light/Dark Mode.

## CAWPILE Math (BookOrbit Compatible)

OrbitPILE matches BookOrbit's native formula (`packages/types/src/cawpile.ts`):

- Seven whole integers from `1` to `10`
- **CAWPILE Score:** `round(sum * 10 / 7) / 10` (one decimal place, e.g. `8.4`, or `10`)
- **Derived Stars:** `floor((tenths + 5) / 10) / 2` (`0.5` to `5.0` stars, no zero-star result)

## Connecting to BookOrbit

1. Open the **Server** tab in OrbitPILE.
2. Enter your BookOrbit URL (for example `https://books.example.com` or a local LAN address like `http://192.168.1.20:3000`).
3. Choose **API Key** (recommended) or **Username & Password**:
   - When creating an API key in BookOrbit, grant **Read & Write** access so OrbitPILE can call `PUT /api/v1/reading-history/:attemptId/cawpile` (falling back to `PUT /api/v1/books/:bookId/cawpile`).
4. Tap **Test & Connect**. OrbitPILE checks `GET /api/v1/app-info` to confirm `cawpile-ratings` support.

## Building & Running

Requires **Xcode 16+** (iOS 17+ deployment target) and [XcodeGen](https://github.com/yonaskolb/XcodeGen). No third-party runtime dependencies.

```bash
xcodegen generate
open OrbitPILE.xcodeproj
```

Run the unit tests from the command line:

```bash
xcodebuild test \
  -project OrbitPILE.xcodeproj \
  -scheme OrbitPILE \
  -destination 'platform=iOS Simulator,name=iPhone 16 Pro'
```

## License

MIT
