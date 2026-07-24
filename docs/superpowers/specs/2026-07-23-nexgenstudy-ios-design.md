# NexGenStudy-IOS — Design Spec

Date: 2026-07-23
Status: Approved for planning

Native SwiftUI client for **NexGen Study** (Corverxis Technologies Ltd). The web
product lives at `/Users/rishinandan/Documents/NexGen/Nexgen_study` — Node/Express
API, Prisma/PostgreSQL, single-file HTML frontend. This app is a native front end
for that same API. Architecture, folder layout, and design-token conventions
follow the sibling project `/Users/rishinandan/Documents/NexGen/NexGen-IOS`
(NexGenChat).

---

## 1. Decisions

| Decision | Choice |
|---|---|
| Backend | Existing Nexgen_study Express API. No Supabase, no client-side Anthropic key. |
| Auth | Email/password + TOTP MFA + forgot/reset password. No OAuth in v1. |
| Tool scope | All 10 tools, ~40 subtools, data-driven from a bundled catalog. |
| Payments | StoreKit 2 in-app purchase, verified server-side by a new Express route. |
| Outputs | Markdown + XAI block, flashcard deck, PDF/DOCX/PPTX export, file upload. |
| Offline | Save generated outputs locally; browse them in a Saved tab. |
| Navigation | Tab bar (Tools / Saved / Account), each tab an internal `NavigationStack`. |

**Explicitly out of scope for v1:** Google/Microsoft OAuth, Sign in with Apple,
response streaming, iPad-specific layouts, widgets, push notifications.

Omitting third-party social login is deliberate: App Store guideline 4.8 makes
Sign in with Apple mandatory the moment any social login ships. Email/password
alone avoids that dependency and the required Prisma `OAuthProvider` migration.

---

## 2. Source-of-truth mapping

| Web artifact | iOS counterpart |
|---|---|
| `src/frontend/public/index.html` `TOOLS` object (line ~599) | `Resources/ToolCatalog.json` |
| `setTool` / `setSubTool` / `renderTool` | `ToolGridView` / `SubToolListView` / `ToolFormView` |
| `generate()` → `POST /api/ai/generate` | `AIAPIService.generate` |
| `mdRender` + `##XAI##` split | `MarkdownView` + `XAISection` |
| `renderFlashcards` / `flipCard` | `FlashcardDeckView` |
| `generatePptx` / `buildStudyPptx` / `exportPDF` | `ChatPptxExporter` / `ChatPDFExporter` / `ChatDocExporter` (ported from NexGen-IOS) |
| `handleUpload` | `fileImporter` + `DocumentTextExtractor` |
| `doSignIn` / `doSignUp` / `nxMFAVerify` | `LoginViewModel` / `SignupViewModel` / `MFAViewModel` |
| `checkUsage` / `updateTrialNav` | `UsageViewModel` |
| `upgradeTo(plan)` (Stripe) | `SubscriptionManager` (StoreKit 2) |

---

## 3. Project structure

Xcode project `NexGenStudy-IOS/NexGenStudy.xcodeproj`, single target `NexGenStudy`,
iOS 17.0 minimum, SwiftUI lifecycle, dark colour scheme only.

```
NexGenStudy/
  App/                      NexGenStudyApp, ContentView (router), AppState, SplashScreenView
  Constants/                AppConfig, APIEndpoints, AppConstants
  DesignTokens/             ColorPalette, Typography, Spacing, Radius
  Core/
    DI/                     DIContainer
    Extensions/             Color+Extensions, View+Extensions, ShareSheet
    Helpers/                KeychainHelper, ZipArchive, PromptTemplate
  Networking/               APIClient, Endpoint, HTTPMethod, NetworkError,
                            AuthAPIService, AIAPIService, UserAPIService,
                            SubscriptionAPIService, ComplianceAPIService
  Domain/Entities/          UserEntity, Plan, UsageSnapshot, GenerationResult
  Custom Components/        PrimaryButton, CustomTextField, CustomSecureField,
                            NexGenLogoMark, ToastView
  Features/
    Authentication/         SignInView, CreateAccountView, MFAView,
                            ForgotPasswordView, ResetPasswordView + ViewModels
    Tools/                  ToolCatalog(+models), ToolGridView, SubToolListView,
                            ToolFormView, DynamicFieldView, ToolFormViewModel
    Output/                 OutputView, MarkdownView, XAISection,
                            FlashcardDeckView, ExportMenu, OutputViewModel
    Subscription/           SubscriptionManager, UpgradeWallView, PlanCardView,
                            UpgradeViewModel, Plan
    Settings/               SettingsView, SettingsViewModel, MFASettingsView
    Privacy/                AIConsentManager, AIConsentView, PrivacyPolicyView,
                            DataExportView, DeleteAccountView
  Resources/                ToolCatalog.json
  Assets.xcassets/
```

### Ported unchanged from NexGen-IOS

`APIClient`, `Endpoint`, `HTTPMethod`, `NetworkError`, `KeychainHelper`,
`ZipArchive`, `Color+Extensions`, `View+Extensions`, `ShareSheet`, `PrimaryButton`,
`CustomTextField`, `CustomSecureField`, `NexGenLogoMark`, `SplashScreenView`,
`DIContainer`, `Spacing`, `Radius`, `Typography`, `ChatPDFExporter`,
`ChatDocExporter`, `ChatPptxExporter`.

Exporters are renamed (`Chat` → `Study` prefix) and re-pointed at
`GenerationResult` instead of chat transcripts; their document-building internals
are unchanged.

`ColorPalette` keeps the NexGen-IOS structure but its hex values come from the
Nexgen_study web CSS custom properties, so the two products stay visually
distinct while sharing one token vocabulary.

---

## 4. Tool catalog

### 4.1 Why data-driven

The web app defines 10 tools and roughly 40 subtools declaratively: each subtool
is a list of form fields, a system prompt, and a prompt-building function. Hand-
porting that as 40 SwiftUI screens would be 40 files that all do the same thing.
One generic renderer driven by a bundled catalog is a smaller diff and makes a
new subtool a data edit rather than a code change.

### 4.2 Schema

`Resources/ToolCatalog.json`, decoded into `Codable` structs:

```swift
struct Tool: Codable, Identifiable {
    let id: String            // "notes", "essay", …
    let title: String         // "Study Notes Generator"
    let subtitle: String
    let icon: String          // SF Symbol name
    let requiredPlan: Plan?   // nil = any plan; "notebook" → .researcher
    let subs: [SubTool]
}

struct SubTool: Codable, Identifiable {
    let id: String            // "from-text"
    let label: String
    let icon: String
    let fields: [Field]
    let system: String        // sent verbatim as the `system` param
    let promptTemplate: String
}

struct Field: Codable, Identifiable {
    let id: String
    let label: String
    let type: FieldType       // text | textarea | select | upload
    let placeholder: String?
    let options: [String]?    // select only
    let rows: Int?            // textarea only
    let optional: Bool        // default false
}
```

### 4.3 Prompt templates

The web `promptFn` is a JavaScript closure and cannot ship in a Swift app. It is
replaced by a string template evaluated by `PromptTemplate.render(_:with:)`:

- `{fieldId}` — substituted with the field's trimmed value.
- `[[ ... ]]` — optional segment. Dropped in full if any `{fieldId}` it contains
  resolves to empty. Nesting is not supported and is not needed.
- Literal braces are not used anywhere in the corpus, so no escape syntax.

Example — the web source

```js
promptFn: function(d){ return 'Study level: '+d.level+'. Topic: '+d.topic+(d.focus?'. Focus on: '+d.focus:'')+'. Document content: """'+d.content+'"""'; }
```

becomes

```
Study level: {level}. Topic: {topic}[[. Focus on: {focus}]]. Document content: """{content}"""
```

Every `promptFn` in `index.html` is either straight concatenation or a single
ternary of this exact shape, so the two constructs cover the whole corpus.

### 4.4 Converter

`tools/build-catalog.mjs` — a one-shot Node script, run manually, not part of the
Xcode build. It reads `Nexgen_study/src/frontend/public/index.html`, evaluates the
`TOOLS` object in a sandboxed context, converts each `promptFn` to a template by
calling it with proxy objects that record property access, decodes the HTML
entity icons to SF Symbol names via a hand-written lookup table, and writes
`Resources/ToolCatalog.json`.

Running it is a deliberate, occasional act — when the web app gains a tool, re-run
and commit the regenerated JSON. Keeping it out of the build avoids coupling the
iOS build to the web repo's presence on disk.

**Cross-check against the team app.** A parallel team build
(`~/Downloads/NexGenStudy`) hand-codes the same tools in `PromptEngine.swift`
(system prompts) and `ToolFormView.swift` (form fields, pickers, and prompt
assembly). These are a cleaner, already-de-HTML-entitied second source. The
converter's output is diffed against them so the catalog's prompts and field
sets match a human-reviewed reference, not only the raw HTML. Two divergences are
resolved in our favour deliberately: the team app ships **9 tools (it omits
`clinical` / Nursing & Medicine)** — we keep all **10**; and the team hand-codes
each form in Swift — we stay data-driven so the 10th tool is a data edit.

The catalog is committed to the iOS repo. The script is a convenience for staying
in sync, not a build dependency.

---

## 5. Navigation and flow

```
SplashScreenView (1.6s)
  └─ ContentView router on AuthenticationManager.state
       ├─ .unauthenticated      → AuthenticationView (sign in / sign up tabs)
       ├─ .mfaChallenge         → MFAView
       └─ .authenticated        → MainTabView
                                    ├─ Tools   → NavigationStack (grid → list → form → output)
                                    ├─ Saved   → NavigationStack (saved list → output)
                                    └─ Account → NavigationStack (settings)
```

`MainTabView` has three tabs, matching the team app's shape (Tools / Saved /
Account). Each tab owns its own `NavigationStack`.

**Tools tab:**

1. `ToolGridView` — 10 cards in a 2-column grid, each showing icon, title,
   subtitle. Researcher-only tools carry a lock badge.
2. `SubToolListView` — the selected tool's subtools as a list.
3. `ToolFormView` — fields rendered from the catalog, Generate button, Clear button.
4. `OutputView` — pushed on success; markdown body, collapsible XAI section,
   copy / save / export toolbar. Flashcard subtool pushes `FlashcardDeckView`.

**Saved tab:** `SavedListView` lists locally stored outputs newest-first; tapping
one reopens it in `OutputView`. Swipe-to-delete; empty state when none.

**Account tab:** `SettingsView` (profile, plan, MFA management, usage, sign out,
delete account).

The web app's top tab strip plus left sidebar collapses into grid → list → form
drill-down inside the Tools tab. `UpgradeWallView` is presented as a sheet from
any screen when the API returns a gated error.

---

## 6. Networking

### 6.1 Client

`APIClient` is ported from NexGen-IOS with one addition: on `401`, it calls
`POST /api/auth/refresh` once, stores the new access token, and retries the
original request. A second `401`, or a failed refresh, clears the session and
routes back to `AuthenticationView`. The refresh is serialised behind an actor so
concurrent 401s trigger exactly one refresh.

**Refresh token transport.** The server never returns a refresh token in a
response body — `POST /api/auth/login` returns only `accessToken`, and
`POST /api/auth/refresh` reads the token from the `refresh_token` httpOnly cookie
(`path=/api/auth/refresh`, 30-day max-age). The app therefore relies on
`URLSession`'s shared `HTTPCookieStorage`, which persists the cookie across
launches and replays it on the refresh call. No backend change, no refresh token
handled in app code.

The ceiling: the refresh cookie lives in the app container's cookie store rather
than the Keychain, so it is less protected than the access token. Marked with a
`ponytail:` comment in `APIClient`. Upgrading means adding `refreshToken` to the
login response body — a small Express change — if the threat model ever demands it.

`AppConfig.baseURL` points at the deployed Render service and is overridable per
build configuration. No API keys ship in the binary — the Anthropic key stays
server-side in the Express app.

### 6.2 Endpoints consumed

| Method | Path | Used by |
|---|---|---|
| POST | `/api/auth/register` | CreateAccountView |
| POST | `/api/auth/login` | SignInView |
| POST | `/api/auth/refresh` | APIClient retry |
| POST | `/api/auth/logout` | SettingsView |
| POST | `/api/auth/forgot-password` | ForgotPasswordView |
| POST | `/api/auth/reset-password` | ResetPasswordView |
| POST | `/api/auth/mfa/setup` | MFASettingsView (enrolment only) |
| POST | `/api/auth/mfa/verify` | MFASettingsView (enrolment only) |
| POST | `/api/auth/mfa/disable` | MFASettingsView |
| POST | `/api/ai/generate` | ToolFormViewModel |
| GET | `/api/ai/usage` | UsageViewModel |
| GET | `/api/users/me` | AppState bootstrap |
| PUT | `/api/users/me` | SettingsView |
| PUT | `/api/users/me/password` | SettingsView |
| GET | `/api/subscriptions/status` | SubscriptionManager |
| POST | `/api/subscriptions/apple-verify` | SubscriptionManager (**new route**) |
| GET | `/api/compliance/privacy-notice` | PrivacyPolicyView |
| POST | `/api/compliance/data-export` | DataExportView |
| POST | `/api/compliance/delete-account` | DeleteAccountView |
| PUT | `/api/compliance/consent` | AIConsentView |
| GET | `/api/compliance/audit-log` | SettingsView |

### 6.3 Auth contracts (verified against `src/api/routes/auth.js`)

These differ from the obvious assumptions and drive the view models:

**Registration returns no session.** `POST /api/auth/register` responds `201`
with `{ message, userId }` only. The app immediately calls `/api/auth/login` with
the same credentials to obtain a session. Email verification is not enforced by
`requireAuth`, so an unverified account can use the app — matching the web.

**MFA is a login re-submission, not a separate endpoint.** When a user has MFA
enabled, `POST /api/auth/login` responds `200` with `{ requiresMfa: true }` and no
token. The app moves to `.mfaChallenge`, collects the six-digit code, and re-posts
`/api/auth/login` with `{ email, password, mfaCode }`. The credentials are held in
memory for the duration of the challenge only and never written to the Keychain.
`/api/auth/mfa/verify` is used exclusively to complete enrolment in Settings.

**Password policy is stricter than the web UI suggests.** The server requires
minimum 8 characters matching `(?=.*[a-z])(?=.*[A-Z])(?=.*\d)` on register,
reset, and change. The web sign-up form says "Min. 6 characters" and is simply
wrong — the server rejects it. The iOS client validates the real rule client-side
and states it in the field hint.

**Password reset is a one-hour emailed JWT.** `POST /api/auth/forgot-password`
always returns `200` regardless of whether the account exists (anti-enumeration);
the UI must show the same neutral confirmation either way. The emailed link
carries a JWT the app cannot intercept without a deep link, so `ResetPasswordView`
accepts a pasted token plus the new password and posts `/api/auth/reset-password`.
A universal link is deferred, not planned.

**Account lockout.** Five failed logins return `423` with a lockout message. Mapped
to its own inline error, distinct from `401`.

### 6.4 Generation request

`POST /api/ai/generate` with `{ tool, subTool, prompt, system }`. Server-side
validation caps `prompt` at 20000 characters and `system` at 8000; the client
checks both before sending and surfaces an inline "input too long" error rather
than letting the server 400. `subTool` is capped at 50 characters, which every
catalog id satisfies.

The server accepts a `stream` flag but ignores it — the response is a single JSON
body. The UI therefore shows a determinate-looking progress state, not a token
stream. Adding streaming is a backend change first; noted, not planned.

Response: `{ text, usage: { inputTokens, outputTokens, model } }`.

---

## 7. Plan gating and subscriptions

All gating is enforced server-side (plan check, trial expiry, daily usage limit,
Researcher-only `notebook`). The client never decides entitlement; it mirrors
server state for display and maps errors to UI:

| Response | UI |
|---|---|
| `403` with `upgradeUrl` | `UpgradeWallView` sheet |
| `429` daily limit | `UpgradeWallView` sheet, limit-specific copy |
| `503` AI unavailable | Retry toast |

`GET /api/ai/usage` drives the toolbar usage pill (`today`, `limit`, `remaining`)
and the trial-days-left badge, mirroring the web `checkUsage` / `updateTrialNav`.

Researcher-only tools are dimmed with a lock badge in `ToolGridView`, but tapping
still routes to the upgrade wall rather than being inert — discovery matters more
than strictness, and the server is the real gate regardless.

### 7.1 StoreKit

`SubscriptionManager` uses StoreKit 2 with products
`nexgen.study.scholar.monthly` and `nexgen.study.researcher.monthly`, configured
in a `Products.storekit` file for local testing (same pattern as NexGen-IOS).

Purchase flow: `Product.purchase()` → verified `Transaction` → send the signed
JWS representation to `POST /api/subscriptions/apple-verify` → server verifies and
updates `User.plan` → client re-fetches `/api/users/me`. `Transaction.updates` is
observed for renewals and refunds and posts the same verify call.

Restore purchases and the required subscription-terms/EULA links live in
`UpgradeWallView`, ported from NexGen-IOS.

### 7.2 Required backend change

**`POST /api/subscriptions/apple-verify` does not exist yet and must be added to
Nexgen_study.** It accepts the signed transaction, verifies it against the App
Store Server API, upserts the `Subscription` row, and sets `User.plan`. The Prisma
`Plan` enum already has `TRIAL` / `SCHOLAR` / `RESEARCHER`, so no migration is
needed; `Subscription` gains an Apple-originated provider value.

This blocks phase P5 only. Phases P0–P4 and P6 do not depend on it.

Stripe checkout is never opened from inside the app — App Store guideline 3.1.1
prohibits it for digital subscriptions.

---

## 8. Output rendering

`OutputView` receives a `GenerationResult` and splits the text on the `##XAI##`
markers the system prompts emit:

- Body → `MarkdownView`, backed by `AttributedString(markdown:)` with
  `.full` interpretation. Headings, bold, lists, and tables are the constructs
  the prompts actually produce; anything unsupported degrades to plain text
  rather than failing.
- XAI block → `XAISection`, a collapsed disclosure group labelled "How I
  approached this", matching the web app's explainability panel.

A generation missing the markers renders body-only with no empty section.

**Flashcards.** The `flash` tool returns JSON cards. `FlashcardDeckView` renders a
swipeable deck with a 3D flip on tap (`rotation3DEffect` plus opacity crossfade).
Malformed JSON falls back to rendering the raw text as markdown.

**Exports.** `ExportMenu` offers PDF, DOCX, and PPTX via the ported exporters,
sharing through `ShareSheet`. PPTX is the meaningful output format for the
`slides` tool; the others apply everywhere.

**Upload.** `upload` fields present a `fileImporter`. `DocumentTextExtractor`
handles PDF via PDFKit, DOCX by unzipping with `ZipArchive` and stripping the XML
in `word/document.xml`, and plain text/markdown/CSV/JSON directly. Extracted text
fills the associated textarea so the user can review and edit before generating —
matching the web app, which only ever sends text.

**Save.** `OutputView` carries a Save action that writes a `SavedOutput` (see §8a)
to local storage, so any generation can be reopened offline from the Saved tab.

---

## 8a. Offline saved outputs

Ported from the team app's `StorageService` / `SavedView`, which our plan
originally lacked.

`SavedOutput` — `Codable` record: `id` (UUID), `tool`, `subTool`, `title`,
`content` (the full markdown, XAI included), `createdAt`.

`SavedOutputStore` — persists an array in `UserDefaults` under one key, JSON
`.iso8601` dates, newest-first, capped at 100 (oldest dropped past the cap).
Methods: `save(_:)`, `loadAll() -> [SavedOutput]`, `delete(id:)`, `deleteAll()`.

This is deliberately `UserDefaults`, not Core Data or files: the payload is a
bounded list of small text blobs, and a store the whole app reads at launch is
smaller than a database stack.

> ponytail: UserDefaults list, hard cap 100. Move to a file or Core Data only if
> saved outputs grow large or need querying.

`SavedListView` (Saved tab) reads `loadAll()`, shows rows (title, tool, date),
swipe-to-delete, and an empty state. Tapping a row pushes `OutputView` in
read-only mode (no re-save, export still available). The title is the first
markdown heading, or the tool label plus timestamp when there is no heading.

**Test:** `SavedOutputStore` round-trips, enforces the 100-item cap, and deletes
by id. Backed by a store pointed at a throwaway `UserDefaults(suiteName:)`.

---

## 9. Error handling

`NetworkError` is ported unchanged and mapped at the view-model boundary:

- Field-level validation errors → inline under the offending field.
- `unauthorized` after a failed refresh → session cleared, routed to sign-in with
  an explanatory banner.
- Gated errors (`403`/`429`) → upgrade sheet.
- Everything else → toast with the `errorDescription`.

Generation failures leave the form populated so the user can retry without
retyping. Nothing is silently swallowed.

---

## 10. Testing

Unit tests only, XCTest, no UI tests:

1. `PromptTemplate` — substitution, optional-segment inclusion and omission,
   missing field, empty-string field.
2. `ToolCatalog` — decodes; every `promptTemplate` references only ids declared
   in its own `fields`; every `select` field has non-empty `options`. This is the
   test that catches converter drift.
3. XAI splitter — marker present, absent, malformed/unclosed.
4. Plan-gate mapping — each status code maps to the intended UI action.
5. `DocumentTextExtractor` — DOCX XML stripping against a small fixture.
6. `SavedOutputStore` — round-trip, 100-item cap, delete by id.

---

## 11. Phases

| Phase | Deliverable | Status |
|---|---|---|
| P0 | Xcode project, folder skeleton, design tokens, DI container, splash, app router | **done** |
| P1 | Networking layer, auth services, sign in / sign up / MFA / forgot / reset, Keychain, refresh-retry | **done** |
| P2 | Converter script, `ToolCatalog.json` (10 tools), `PromptTemplate`, `ToolGridView` → `SubToolListView` → `ToolFormView` | planned |
| P3 | `AIAPIService.generate`, `OutputView`, markdown + XAI, usage pill, `MainTabView` shell | planned |
| P4 | Flashcard deck, PDF/DOCX/PPTX export, file upload extraction | planned |
| P4.5 | `SavedOutput` + `SavedOutputStore` + Saved tab + Save action on output | planned |
| P5 | `apple-verify` backend route, StoreKit `SubscriptionManager`, `UpgradeWallView` | planned |
| P6 | Settings, MFA management, AI consent, privacy policy, data export, account deletion | planned |
| P7 | Assets, app icon, launch screen, App Store metadata, submission prep | planned |

P0 and P1 are complete (16 commits, 61 tests). The `MainTabView` shell — replacing
the P0 `ToolGridPlaceholderView` with the three-tab structure — lands in P3 once
there is a real tool grid to host. P4.5 (offline saved) depends only on P3's
`OutputView`. P5 carries the backend dependency; P4, P4.5, and P6 are otherwise
independent.

## 12. What we deliberately do NOT take from the team app

The parallel team build (`~/Downloads/NexGenStudy`) is a useful reference but
carries choices we reject:

- **Stripe web checkout** (`UIApplication.open` to `buy.stripe.com` and hardcoded
  `checkoutURL`). App Store guideline 3.1.1 rejects this for digital
  subscriptions. We use StoreKit 2 (§7.1). Not negotiable for submission.
- **9 tools** (omits `clinical`). We keep 10.
- **Zero tests.** We keep the TDD suite.
- **Password check of length only.** We enforce the server's full
  upper/lower/digit rule client-side (§6.3).
- **Exports and file upload advertised but unimplemented** (README lists PDF /
  PPTX / upload; no exporter or file-picker code exists). We build them in P4.
- **QR enrolment via an external image host** (`api.qrserver.com`). We render the
  otpauth secret and let the user's authenticator app scan or hand-enter it,
  keeping MFA enrolment free of a third-party network dependency.

Bundle id stays `com.W9464NC4J7.nexgenstudy` for now (the team app uses
`com.corverxis.nexgenstudy`); revisit before submission when the App Store Connect
team is settled.
