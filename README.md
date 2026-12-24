# NexGen Study — iOS

Native SwiftUI client for **NexGen Study** (Corverxis Technologies Ltd), the AI
academic companion. Talks to the existing `Nexgen_study` Express/Prisma backend —
the same API the web app uses. iOS 17+, Swift 5, no third-party dependencies.

## What it does

Ten AI study tools (notes, essays, lectures, research, presentations, flashcards,
citations, NexGen Notebook, STEM, nursing/medicine) rendered from a bundled data
catalog, generated against the backend, with an Explainable-AI panel, flip-deck
flashcards, PDF/Word/PowerPoint export, PDF/text file import, an automatic
on-device History (Nursing & Medicine is never saved), StoreKit subscriptions verified server-side, and a full settings screen
(MFA, privacy, GDPR export, in-app account deletion).

## Design

The UI follows the Corverxis brand: navy `#001A30` and logo cyan `#00C8FF`, with
the nested-hexagon mark drawn in code (`NexGenLogoMark`). Users can switch
between **Navy** (dark) and **Light** with the sun/moon button in any top bar or
under Account → Appearance; the choice is stored in `@AppStorage("ns_theme")`.
Navigation and tab bars stay navy in both themes. Colours are dynamic, so every
`AppColor` token adapts automatically (`DesignTokens/ColorPalette.swift`).

Tabs: **Home** (ask box that routes to the right tool, recent work, quick tools),
**Tools**, **History** and **Account**.

## Build & test

```bash
# Test (Debug)
xcodebuild test -project NexGenStudy.xcodeproj -scheme NexGenStudy \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro'

# Release build check
xcodebuild build -project NexGenStudy.xcodeproj -scheme NexGenStudy \
  -configuration Release -destination 'platform=iOS Simulator,name=iPhone 17 Pro'
```

Set `AppConfig.baseURL` (`NexGenStudy/Constants/AppConfig.swift`) to your deployed
backend before running against real data. A local `Products.storekit` config lets
you exercise the subscription UI in the simulator.

## Structure

```
NexGenStudy/
  App/          entry point, AppState, splash, root router, MainTabView
  Constants/    AppConfig, APIEndpoints, AppConstants
  DesignTokens/ brand colours (navy/light), theme, type, spacing, radius
  Core/         DI container, extensions, helpers (Keychain, ZipArchive,
                PromptTemplate, DocumentTextExtractor, QRCodeGenerator)
  Networking/   APIClient (single-flight 401 refresh), endpoint builder,
                Auth / AI / Subscription / Compliance services
  Domain/       Plan, UserEntity
  Custom Components/  buttons, fields, logo, brand components, error banner
  Features/
    Authentication/  sign in / up, MFA, password reset
    Home/            Home tab and the ask-box router
    Tools/           catalog models + store, tool list, tool workspace, dynamic form
    Output/          generation result, markdown, XAI, flashcards, exporters
    Saved/           on-device history store + History tab
    Subscription/    StoreKit manager, entitlement, upgrade wall
    Settings/        full settings, MFA management
    Privacy/         privacy policy, delete account, AI consent
  Resources/    ToolCatalog.json (the 10-tool catalog)
```

## Phase map

| Phase | Scope | Status |
|---|---|---|
| P0 | Project scaffold, tokens, DI, splash, router | done |
| P1 | Networking, auth (email/pass + MFA + reset), Keychain | done |
| P2 | Tool catalog + prompt template + dynamic forms | done |
| P3 | Generation, output (markdown + XAI), usage pill, tab shell | done |
| P4 | Flashcards, PDF/Word/PowerPoint export, file upload | done |
| P4.5 | Offline saved outputs + Saved tab | done |
| P5 | StoreKit subscriptions + `apple-verify` backend route + upgrade wall | done |
| P6 | Full settings: MFA mgmt, privacy, data export, delete account | done |
| P7 | Display name, App Store metadata, submission prep | done |

~130 unit tests. Design and per-phase plans are in `docs/superpowers/`.

## Known ceilings

- **Apple IAP** needs App Store Connect products + credentials + the Prisma
  migration to actually complete a purchase — see
  `Nexgen_study/docs/APPLE_IAP_SETUP.md`. The verify route fails closed until then.
- **DOCX file reading** is deferred (iOS ships no unzip/inflate); PDF and plain-text
  import work, and pasting text is always available.
- The **app icon** is the shared NexGen brand mark — replaceable with a
  Study-specific icon without code changes.
- Signing, archiving, and upload are manual provisioned steps — see
  `docs/SUBMISSION_CHECKLIST.md`.
