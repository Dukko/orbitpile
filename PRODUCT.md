# Product

<!-- impeccable:product-schema 1 -->

## Platform

ios

## Stack

Native iOS app (SwiftUI, iOS 17+, Swift 6, XcodeGen `project.yml`, zero third-party runtime dependencies, URLSession + Security Keychain + UIKit Impact/Notification Haptics)

## Users

Readers who track finished books on a self-hosted BookOrbit server and experience decision paralysis or executive-function friction when assigning star ratings—especially neurodivergent readers who benefit from one-step-at-a-time structure, plain-language prompts, and concrete anchors.

## Product Purpose

OrbitPILE turns "how many stars should I give this book?" into a calm, playful, gestural step-by-step CAWPILE rating ritual (C-A-W-P-I-L-E) that connects directly to a live BookOrbit instance to pull recently finished unrated books (and browse or re-rate already-rated books) and write native CAWPILE scores plus derived half-star ratings back to BookOrbit.

## Positioning

Built specifically as a gestural-first, neurodivergent-affirming CAWPILE companion for BookOrbit's native CAWPILE API—breaking a 7-category 1–10 rating into a single focused prompt per step with an optional "narrow it down" vibe funnel, concrete per-number examples, tactile haptic scrubbing, and guilt-free local draft pausing.

## Operating Context

iPhone (portrait-first, iOS 17+) used right after finishing an ebook or audiobook (often in bed or on the couch, in both Light and Dark Mode). Connects directly to a live BookOrbit server via URL + Read/Write API Key (`X-API-Key`) or username/password login (`POST /api/v1/auth/login`), with an interactive Demo Mode preloaded with realistic finished unrated and rated books so anyone can try the full flow before connecting a server.

## Capabilities and Constraints

- Native BookOrbit CAWPILE API integration: `GET /api/v1/app-info`, `GET /api/v1/reading-history`, `PUT /api/v1/reading-history/:attemptId/cawpile` (with fallback to `PUT /api/v1/books/:bookId/cawpile` if an attempt returns 404), `DELETE /api/v1/reading-history/:attemptId/cawpile`, and authenticated `GET /api/v1/books/:id/thumbnail` covers.
- Exact BookOrbit CAWPILE math: 7 whole integers `1...10`, score = `round(sum * 10 / 7) / 10`, stars = `floor((tenths + 5) / 10) / 2` (`0.5...5.0`).
- Supports both `fiction` (Characters, Atmosphere, Writing, Plot, Intrigue, Logic, Enjoyment) and `nonfiction` (Credibility, Authenticity, Writing, Personal impact, Intrigue, Logic, Enjoyment) variants matching BookOrbit's official schema and labels.
- Guided "narrow it down" 3-band vibe helper (1–4, 5–7, 8–10) before fine-tuning with gestures.
- Local draft persistence for mid-book pause and resume without losing progress.
- Browse and re-rate already-rated books (and upgrade legacy stars-only reads) as well as recently finished unrated ones.
- Zero third-party runtime dependencies; credentials stored in iOS Keychain; local/LAN HTTP servers allowed via `NSAllowsLocalNetworking`.

## Brand Commitments

Name: **OrbitPILE**. Playful, encouraging, zero-shame, neurodivergent-affirming tone. Never guilt-trip unfinished drafts or unrated backlogs.

## Evidence on Hand

API contract and CAWPILE slot definitions verified directly against `bookorbit/bookorbit` (`server/test/cawpile-ratings.e2e-spec.ts`, `packages/types/src/cawpile.ts`, `client/src/locales/en.json`). Demo Mode ships synthetic sample books clearly labeled as "Demo Library".

## Product Principles

1. One question at a time—never confront the reader with a 7-row spreadsheet wall.
2. Concrete examples over abstract numbers—every step explains what to notice, what not to overthink, and gives anchors for every score from 1 to 10.
3. Gesture-first with full tap and VoiceOver parity—tactile scrubbing and horizontal swiping paired with accessible direct controls.
4. Pause anytime without losing progress—drafts save cleanly and resume quietly.
5. Faithful to BookOrbit's native CAWPILE data model and reading history.

## Accessibility & Inclusion

Neurodivergent-affirming pacing, Dynamic Type across all text styles, VoiceOver adjustable actions on the score scrubber, 44×44pt minimum tap targets, Reduce Motion crossfade fallback, and Light/Dark Mode semantic contrast.
