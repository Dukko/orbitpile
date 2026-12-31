---
name: OrbitPILE
description: Two-color risograph zine companion app for calm, neurodivergent-affirming CAWPILE book ratings on BookOrbit.
colors:
  newsprint: "#F6F1E7"
  paper-white: "#FFFDF8"
  paper-muted: "#F1E9D9"
  indigo-night: "#131A29"
  slate-card: "#1C2539"
  slate-muted: "#263149"
  cobalt: "#1F4E8C"
  cobalt-dark: "#82ACEB"
  cobalt-solid-dark: "#3E6EB8"
  cobalt-tint: "#E3ECF8"
  coral: "#E0523E"
  coral-dark: "#F07B67"
  coral-tint: "#FBE4DF"
  teal: "#2D6A5F"
  teal-dark: "#67C2AD"
  ink: "#192438"
  ink-dark: "#F3EFE6"
  secondary-ink: "#4A566C"
  secondary-ink-dark: "#B0BED5"
  border: "#D9CFC0"
  border-dark: "#3D4D6B"
  stamp-outline: "#B7C6DC"
typography:
  large-title:
    fontFamily: "SF Pro, -apple-system, sans-serif"
    fontSize: "2.125rem"
    fontWeight: 700
    lineHeight: 1.15
  score-display:
    fontFamily: "SF Pro Rounded, -apple-system, sans-serif"
    fontSize: "3rem"
    fontWeight: 900
    lineHeight: 1.05
    fontFeature: "tnum"
  title:
    fontFamily: "SF Pro, -apple-system, sans-serif"
    fontSize: "1.25rem"
    fontWeight: 800
    lineHeight: 1.2
  headline:
    fontFamily: "SF Pro, -apple-system, sans-serif"
    fontSize: "1.0625rem"
    fontWeight: 700
    lineHeight: 1.25
  body:
    fontFamily: "SF Pro, -apple-system, sans-serif"
    fontSize: "1rem"
    fontWeight: 400
    lineHeight: 1.4
  stamp-label:
    fontFamily: "SF Pro, -apple-system, sans-serif"
    fontSize: "0.75rem"
    fontWeight: 800
    lineHeight: 1.2
    fontFeature: "tnum"
rounded:
  cover-mini: "5px"
  chip: "6px"
  tile: "9px"
  cta: "12px"
  card: "14px"
  hero-card: "18px"
  pill: "999px"
spacing:
  xs: "4px"
  sm: "8px"
  md: "12px"
  lg: "16px"
  page: "18px"
  section: "22px"
components:
  button-primary:
    backgroundColor: "{colors.coral}"
    textColor: "#FFFFFF"
    rounded: "{rounded.cta}"
    height: "50px"
  button-disabled:
    backgroundColor: "{colors.paper-muted}"
    textColor: "{colors.secondary-ink}"
    rounded: "{rounded.cta}"
    height: "50px"
  card-standard:
    backgroundColor: "{colors.paper-white}"
    rounded: "{rounded.card}"
    padding: "12px"
  card-hero:
    backgroundColor: "{colors.paper-white}"
    rounded: "{rounded.hero-card}"
    padding: "18px"
  stamp-tile-scored:
    backgroundColor: "{colors.cobalt}"
    textColor: "#FFFFFF"
    rounded: "{rounded.tile}"
  stamp-tile-active:
    backgroundColor: "{colors.coral}"
    textColor: "#FFFFFF"
    rounded: "{rounded.tile}"
---

# Design System: OrbitPILE

## Overview

**Creative North Star: "Zine Stamp"**

OrbitPILE treats book rating like stamping a cheerful two-color risograph zine—warm newsprint paper, bold cobalt structure, coral-vermilion action ink, and tactile rubber-stamp letter tiles (`C A W P I L E`). Instead of confronting readers with a sterile spreadsheet wall or vague 5-star guesswork, every screen keeps one clear task in view with plain-language guides, concrete examples, and zero guilt.

The interface stays grounded in native iOS HIG structure: standard `TabView`, large-title `NavigationStack`, semantic Dynamic Type, SF Symbols, and native inset grouped `Form` settings. The risograph world contributes four disciplined elements only—adaptive newsprint/indigo-night palette, solid ink-bordered cards, strict tabular numerals, and the signature `C A W P I L E` stamp rail and scrubber.

**Key Characteristics:**
- Adaptive two-color risograph inks on warm newsprint (Light) and deep indigo-night slate (Dark).
- One offset-shadow hero card per focal surface; secondary cards remain flat with crisp borders.
- Rubber-stamp `C A W P I L E` letter tiles providing instant progress, state, and direct navigation.
- Strict tabular digits (`monospacedDigit()`) across every score tile, counter, and decimal reveal.
- Native iOS Liquid Glass bars, SF Symbols, Dynamic Type, Reduce Motion support, and 44×44pt minimum touch targets.

## Colors

A restrained, high-contrast two-ink print palette paired with semantic teal for high-band confirmation and full Light/Dark adaptation.

### Primary
- **Zine Cobalt** (`#1F4E8C` light / `#82ACEB` dark text, `#3E6EB8` dark fill): Structural borders, scored letter tiles, section headers, and secondary navigation actions.
- **Zine Coral-Vermilion** (`#E0523E` light / `#F07B67` dark): Primary calls to action, the active rating step tile, star ratings, low-band vibe accents (`1–4`), and active tab tint.

### Secondary
- **Press Teal** (`#2D6A5F` light / `#67C2AD` dark): High-band vibe accents (`8–10`), live connection indicator dot, and completion/reveal confirmation stamps.

### Neutral
- **Warm Newsprint / Indigo Night** (`#F6F1E7` light / `#131A29` dark): App canvas background.
- **Warm White / Slate Card** (`#FFFDF8` light / `#1C2539` dark): Primary card surface.
- **Paper Muted / Slate Muted** (`#F1E9D9` light / `#263149` dark): Metadata chips and disabled button fills.
- **Deep Ink / Off-White Ink** (`#192438` light / `#F3EFE6` dark): Primary copy.
- **Secondary Ink** (`#4A566C` light / `#B0BED5` dark): Authors, dates, captions, and disabled button text.
- **Hairline Border** (`#D9CFC0` light / `#3D4D6B` dark): Standard card borders and horizontal dividers.

### Named Rules
**The Two-Ink Action Rule.** Coral-vermilion marks the primary action or active current step—never use coral as passive decorative fill on inactive cards.
**The Crisp Disabled Rule.** Disabled buttons use muted paper fill with `secondaryInk` text and a hairline border so labels stay legible while unmistakably inactive.

## Typography

**UI & Display Face:** SF Pro (system) with SF Pro Rounded exclusively for large score numerals (`1–10` readout and Reveal average).
- Follows iOS Dynamic Type styles across all views; strict **11 pt floor** (`caption2` minimum).
- All numbers use `monospacedDigit()` so scores never jump horizontally while scrubbing.

### Hierarchy
- **Large Title** (Bold, `NavigationStack` native): Screen titles (`To Rate`, `History`, `Server`).
- **Score Display** (SF Pro Rounded Black, 48–56 pt, tabular): Hero decimal average on Reveal and active letter readout inside Rating Studio.
- **Title** (Heavy, Title3/Title2): Featured book title and active CAWPILE category name.
- **Headline** (Bold): Primary buttons, section headers, and breakdown score values.
- **Body / Subheadline** (Regular/Medium): Plain-language guides, anchor examples, and book metadata.
- **Stamp Label** (Heavy/Black, Caption/Caption2, tabular): `C A W P I L E` tile letters and score chips.

## Layout

- **Portrait-first iPhone layout** with `18 pt` horizontal page padding (`16 pt` inside full-screen Rating Studio).
- **Spacing rhythm:** `4–8 pt` inside compact chip/tile clusters, `10–12 pt` between queue cards, `18–22 pt` between distinct sections.
- **Tab structure:** Native 3-tab `TabView` (`To Rate`, `History`, `Server`) with Rating Studio presented as a focused `.fullScreenCover`.
- **Single-stage focus:** Inside Rating Studio, one CAWPILE letter owns the full scrollable canvas above a pinned Back/Next action bar.

## Elevation & Depth

- **Flat risograph layering** for standard cards (`1.5 pt` border stroke, zero drop shadow).
- **Solid Offset Print Shadow** (`4 pt` X, `4 pt` Y, cobalt solid, zero blur) reserved strictly for the single hero card on `To Rate` and the final score card on `RatingRevealView`.
- **System Liquid Glass** handles tab bar and navigation bar translucency natively.

## Shapes

- **Continuous rounded corners** across all surfaces: `18 pt` hero cards, `14 pt` standard cards, `12 pt` primary buttons, `9 pt` interactive stamp tiles, `6–7 pt` metadata chips and mini covers, capsules for status tags.
- **Full borders only**—never apply a colored accent bar down one side of a rounded card.

## Components

- **Hero Book Card (`ToRateQueueView`)**: `2 pt` cobalt border with `4×4 pt` solid cobalt offset shadow, typographic cover, title, author, inline metadata chips beneath the title, `MiniCawpileStrip`, and full-width coral CTA.
- **Queue / History Card**: `1.5 pt` border on `card` surface, cover thumbnail (or authored Demo Mode cover with SF Symbol format mark), title/author/date, right-aligned status pill or score/stars, and optional `MiniCawpileStrip`.
- **Interactive Stamp Rail (`CawpileLetterRail`)**: 7 equal-width letter tiles (`>= 44 pt` tall) plus trailing `Sum`/`End` button. Solid cobalt = scored, solid coral = active, outlined newsprint = waiting, solid teal = reveal ready. Full VoiceOver labels describe category name, score, and current step.
- **Gestural Score Track (`GesturalScoreTrack`)**: 10 notched `1–10` buttons inside a horizontal `DragGesture` track with light haptic detents per integer tick, band-tinted highlights matching the selected `VibeBand` (`1–4` coral, `5–7` cobalt, `8–10` teal), and VoiceOver `.accessibilityAdjustableAction`.
- **Vibe Funnel Cards**: 3-column optional band selector (`1–4`, `5–7`, `8–10`) with category-specific plain-language titles that seed the scrubber without locking the user in.
- **Star Rating (`StarRatingView`)**: SF Symbol stars (`star.fill`, `star.leadinghalf.filled`, `star`) only—never raw Unicode glyphs or emojis.

## Do's and Don'ts

### Do:
- **Do** use semantic `ZineTheme` colors so Light Mode newsprint (`#F6F1E7`) and Dark Mode indigo-night (`#131A29`) stay balanced and legible.
- **Do** apply `monospacedDigit()` on every number, counter, tile badge, and rating readout.
- **Do** keep tap targets at least `44×44 pt` and provide tap + VoiceOver alternatives to drag/swipe gestures.
- **Do** keep status chips and metadata beneath book titles rather than as floating eyebrows above headings.
- **Do** save partial drafts automatically and offer guilt-free **Save & Pause**.

### Don't:
- **Don't** place a colored accent stripe down one side of a rounded card or cover.
- **Don't** stack multiple offset-shadow hero cards on the same screen—reserve the offset shadow for the single focal card.
- **Don't** use raw Unicode stars or emojis in place of SF Symbols.
- **Don't** render disabled buttons with unreadable low-contrast white-on-gray text.
- **Don't** use font sizes below `11 pt` (`caption2`).
