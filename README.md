# OrbitPILE

A native iOS app and self-hosted web app for [BookOrbit](https://github.com/bookorbit/bookorbit) built around the **CAWPILE** book rating method.

Picking a 1 to 5 star rating after finishing a book can feel weirdly hard. OrbitPILE breaks it into seven calm, step-by-step prompts with plain explanations, an optional 3-band **"Narrow it down"** helper, and a short example for every number from 1 to 10.

## Features

- **Gestural CAWPILE Studio:** Slide across 1 to 10 tiles with haptic ticks (or tap numbers directly, or use keyboard arrows / VoiceOver) while seeing what each score feels like.
- **"Narrow it down" helper:** Start with a rough band (`1–4`, `5–7`, or `8–10`) before fine-tuning.
- **Fiction & Non-fiction variants:** Matches BookOrbit's native CAWPILE schema and official labels:
  - **Fiction:** Characters, Atmosphere, Writing, Plot, Intrigue, Logic, Enjoyment
  - **Non-fiction:** Credibility, Authenticity, Writing, Personal impact, Intrigue, Logic, Enjoyment
- **Direct BookOrbit sync:** Connects using a **Read & Write API Key** (`X-API-Key`) or **Username & Password** login. On iOS, credentials stay in the iOS Keychain; on Docker, requests flow through a built-in allowlisted proxy so BookOrbit's production CORS policy never gets in the way.
- **Pause & resume drafts:** Save partial ratings locally at any step and pick them up later.
- **History & re-rating:** Filter finished reads (`All`, `CAWPILE`, `Unrated`, `Stars`), upgrade stars-only ratings to CAWPILE, inspect 7-letter breakdowns, re-rate books, or remove a breakdown while keeping the star rating.
- **Demo Library:** Try the full flow right away with sample finished reads before connecting your server.
- **Accessibility:** Light and Dark Mode, Dynamic Type / responsive layouts, 44x44pt minimum tap targets, keyboard and VoiceOver slider support, and Reduce Motion support.

## Self-Hosting (Community Web / Docker Edition)

OrbitPILE ships a lightweight multi-arch Docker image (`linux/amd64`, `linux/arm64`) with a zero-dependency Node server and built-in BookOrbit API proxy. You can run it right next to your BookOrbit container and add it to your phone's home screen as a PWA.

### Quick start with Docker Compose

```yaml
services:
  orbitpile:
    image: ghcr.io/dukko/orbitpile:latest
    container_name: orbitpile
    ports:
      - "8080:8080"
    environment:
      # Optional: preconfigure your BookOrbit instance
      # BOOKORBIT_URL: http://bookorbit:3000
      # Optional: inject a Read & Write API key server-side (never sent to browsers)
      # BOOKORBIT_API_KEY: bo_your_read_write_api_key
      # Optional: allow custom BookOrbit URLs even when BOOKORBIT_URL is set
      # ALLOW_CUSTOM_SERVER: "true"
    restart: unless-stopped
```

Then open `http://your-server:8080` and connect on the **Server** tab (or let `BOOKORBIT_URL` + `BOOKORBIT_API_KEY` connect automatically on load).

### Proxy environment variables

| Variable | Default | Purpose |
|---|---|---|
| `PORT` | `8080` | HTTP port inside the container. |
| `HOST` | `0.0.0.0` | Listen address. |
| `BOOKORBIT_URL` | unset | Optional default/locked BookOrbit server URL. |
| `BOOKORBIT_API_KEY` | unset | Optional server-side Read & Write API key injected only by the proxy. Never returned by `/api/config`. |
| `ALLOW_CUSTOM_SERVER` | `true` if `BOOKORBIT_URL` is unset, `false` if set | Prevents open-proxy SSRF when OrbitPILE is bound to a single BookOrbit server. |

### Run web locally without Docker

```bash
cd web
npm install
npm test
npm run build
npm start
```

## CAWPILE Math (BookOrbit Compatible)

OrbitPILE matches BookOrbit's native formula (`packages/types/src/cawpile.ts`):

- Seven whole integers from `1` to `10`
- **CAWPILE Score:** `round(sum * 10 / 7) / 10` (one decimal place, e.g. `8.4`, or `10`)
- **Derived Stars:** `floor((tenths + 5) / 10) / 2` (`0.5` to `5.0` stars, no zero-star result)

## Connecting to BookOrbit

1. Open the **Server** tab in OrbitPILE.
2. Enter your BookOrbit URL (for example `https://books.example.com` or `http://192.168.1.20:3000`).
3. Choose **API Key** (recommended) or **Username & Password**:
   - When creating an API key in BookOrbit, grant **Read & Write** access so OrbitPILE can call `PUT /api/v1/reading-history/:attemptId/cawpile` (falling back to `PUT /api/v1/books/:bookId/cawpile`).
4. Tap **Test & Connect**. OrbitPILE checks `GET /api/v1/app-info` to confirm `cawpile-ratings` support.

## Building the Native iOS App

Requires **Xcode 16+** (iOS 17+ deployment target) and [XcodeGen](https://github.com/yonaskolb/XcodeGen). No third-party runtime dependencies.

```bash
xcodegen generate
open OrbitPILE.xcodeproj
```

Run the iOS unit tests:

```bash
xcodebuild test \
  -project OrbitPILE.xcodeproj \
  -scheme OrbitPILE \
  -destination 'platform=iOS Simulator,name=iPhone 16 Pro'
```

## License

MIT
