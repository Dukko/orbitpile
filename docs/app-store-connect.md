# App Store Connect Submission Pack: OrbitPILE v1.0

Metadata and checklist for the iOS app record **`com.dukko.orbitpile`** (Team ID **`7JMGXTD37C`**).

## 1. App Information

- **Name:** `OrbitPILE`
- **Subtitle (max 30 chars):** `CAWPILE ratings for BookOrbit` *(29 chars)*
- **Bundle ID:** `com.dukko.orbitpile`
- **SKU:** `orbitpile-ios-v1`
- **Primary Category:** `Books`
- **Secondary Category:** `Utilities`
- **Primary Language:** `English (U.S.)`
- **Content Rights:** Does not contain third-party content
- **Age Rating:** `4+`

## 2. Version 1.0 Listing Copy

- **Promotional Text (max 170 chars):**
  > Rate finished books from your BookOrbit server one calm step at a time using CAWPILE, with concrete examples, tactile scrubbing, and resumable drafts.

- **Keywords (max 100 chars):**
  `bookorbit,cawpile,book,rating,review,reading,tracker,library,selfhosted,ebook,audiobook`

- **Support URL:** `https://github.com/Dukko/orbitpile/issues`
- **Marketing URL:** `https://github.com/Dukko/orbitpile`
- **Privacy Policy URL:** `https://github.com/Dukko/orbitpile/blob/main/PRIVACY.md`

- **Description:**
  ```text
  OrbitPILE is a native iOS companion app for self-hosted BookOrbit servers, built around the CAWPILE book rating method.

  Picking a 1 to 5 star rating right after finishing a book can feel weirdly hard. OrbitPILE breaks it into seven calm, one-question-at-a-time steps with plain explanations and concrete examples for every score from 1 to 10.

  Features
  • Step-by-step CAWPILE studio for both Fiction and Non-fiction variants
  • Optional "Narrow it down" helper (1–4, 5–7, 8–10) before fine-tuning
  • Tactile 1–10 scrubbing with haptic detents, direct taps, and VoiceOver support
  • Save & Pause local drafts so you can stop midway without losing progress
  • Direct BookOrbit sync using a Read & Write API Key or username/password login (stored in iOS Keychain)
  • Browse History to inspect 7-letter breakdowns, upgrade stars-only books, or re-rate past reads
  • Built-in Demo Library so you can try the full app before connecting a server

  OrbitPILE collects no analytics, ads, or personal data. All server requests go directly to the BookOrbit instance you configure.
  ```

## 3. App Privacy Answers

- **Data Collection:** **No** (`Data Not Collected`)
- Matches `OrbitPILE/PrivacyInfo.xcprivacy`:
  - `NSPrivacyTracking = false`
  - `NSPrivacyTrackingDomains = []`
  - `NSPrivacyCollectedDataTypes = []`
  - `NSPrivacyAccessedAPICategoryUserDefaults`: `CA92.1`
- **Export Compliance:** `ITSAppUsesNonExemptEncryption = false` is configured in `project.yml` / `Info.plist`.

## 4. App Review Notes

```text
No account or server is required to review OrbitPILE.

Demo Library (Default):
- On first launch, OrbitPILE loads a local Demo Library with sample finished books and one paused draft ("The Glass Observatory").
- Reviewers can tap Resume at Plot, explore the guides, use the "Narrow it down" helper, scrub scores from 1 to 10, save ratings in memory, browse/filter History, and re-rate or remove CAWPILE breakdowns with no backend required.

Optional BookOrbit Server Connection:
- Open the Server tab to connect a self-hosted BookOrbit server via URL + Read & Write API key or username/password.
- Local Network permission (NSLocalNetworkUsageDescription) is used only when connecting a server on the user's local network.
```

## 5. Creating the App Record & Uploading

1. In [App Store Connect](https://appstoreconnect.apple.com) -> **Apps** -> **+** -> **New App**:
   - **Platforms:** iOS
   - **Name:** `OrbitPILE`
   - **Primary Language:** English (U.S.)
   - **Bundle ID:** `com.dukko.orbitpile` (Team `7JMGXTD37C`)
   - **SKU:** `orbitpile-ios-v1`
2. Run `./scripts/release_testflight.sh` from the repo root to check `VERSION`, archive a Release build, and upload it to TestFlight.
3. For follow-up TestFlight builds on `1.0.0`, run `python3 scripts/bump_version.py --build` before running `./scripts/release_testflight.sh`.
