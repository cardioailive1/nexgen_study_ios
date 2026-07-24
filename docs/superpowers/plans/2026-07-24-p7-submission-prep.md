# NexGenStudy-IOS — P7: Assets and Submission Prep Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Get the app submission-ready: correct display name, a Release build that compiles, App Store listing metadata, a submission checklist, and a project README. Actual signing, archiving, and upload are manual provisioned steps — documented, not run here.

**Architecture:** Configuration and documentation only. No new app code.

## Global Constraints

- Deployment target 17.0, Swift 5.0, dev team `W9464NC4J7`, bundle id `com.W9464NC4J7.nexgenstudy`.
- Project root `/Users/rishinandan/Documents/NexGen/NexGenStudy-IOS`.
- Test/verify command:
  `xcodebuild test -project NexGenStudy.xcodeproj -scheme NexGenStudy -destination 'platform=iOS Simulator,name=iPhone 17 Pro'`
- Release build check:
  `xcodebuild build -project NexGenStudy.xcodeproj -scheme NexGenStudy -configuration Release -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -derivedDataPath /tmp/nexgenstudy-release`
- The `.storekit` reference stays in the scheme; it is a development testing aid and does not ship in the archive.

---

### Task 1: Display name and Release build

**Files:**
- Modify: `NexGenStudy.xcodeproj/project.pbxproj` (add `INFOPLIST_KEY_CFBundleDisplayName`)

**Interfaces:**
- Produces: the home-screen name reads "NexGen Study" (with a space), not "NexGenStudy".

The app icon is the NexGen brand mark carried over from the shared assets; it is a
valid placeholder. A Study-specific icon can replace `AppIcon-1024.png` later
without any code change.

- [ ] **Step 1: Add the display name to both target configs**

Add `INFOPLIST_KEY_CFBundleDisplayName = "NexGen Study";` to the two `NexGenStudy` target build-setting blocks (the Debug and Release configs that already carry `INFOPLIST_KEY_ITSAppUsesNonExemptEncryption = NO;`). Insert immediately after that encryption line in each. Do NOT add it to the test-target configs.

Verify with:

```bash
grep -c "INFOPLIST_KEY_CFBundleDisplayName" NexGenStudy.xcodeproj/project.pbxproj
```

Expected: `2`.

- [ ] **Step 2: Confirm the project still lints**

```bash
plutil -lint NexGenStudy.xcodeproj/project.pbxproj
```

Expected: `OK`.

- [ ] **Step 3: Run the test suite (Debug)**

Run the test command. Expected: `** TEST SUCCEEDED **`.

- [ ] **Step 4: Verify a Release build compiles**

```bash
xcodebuild build -project NexGenStudy.xcodeproj -scheme NexGenStudy \
  -configuration Release \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  -derivedDataPath /tmp/nexgenstudy-release 2>&1 | tail -5
```

Expected: `** BUILD SUCCEEDED **`. This catches Release-only issues (whole-module optimisation, `#if DEBUG` gaps) that the Debug test run misses.

- [ ] **Step 5: Commit**

```bash
git add NexGenStudy.xcodeproj/project.pbxproj
git commit -m "chore: set the app display name to NexGen Study"
```

---

### Task 2: App Store metadata

**Files:**
- Create: `docs/APP_STORE.md`

**Interfaces:**
- Produces: the listing text and privacy-label answers for App Store Connect.

- [ ] **Step 1: Write `docs/APP_STORE.md`**

Include:
- **Name:** NexGen Study
- **Subtitle** (≤30 chars): "AI study companion"
- **Promotional text** (≤170 chars).
- **Description:** the 10 tools, XAI, flashcards, exports, offline saving, MFA; academic-integrity framing.
- **Keywords** (≤100 chars, comma-separated).
- **Support URL:** https://corverxis.com — **Marketing URL:** https://corverxis.com
- **Category:** Education (primary), Productivity (secondary).
- **Age rating:** 4+ (no objectionable content; note the AI-generated-content consideration).
- **Privacy nutrition labels:** Data linked to the user — email, name (account); usage data (generations count). Data NOT collected — prompt/output content is not retained (per privacy notice). Third parties: Apple (payments), Anthropic/NexGen Ultra (AI processing, session-only), Render (hosting).
- **In-app purchases:** Scholar (`nexgen.study.scholar.monthly`), Researcher (`nexgen.study.researcher.monthly`) — auto-renewable, one subscription group.
- **App Review notes:** a working demo account (email + password) is REQUIRED because the whole app is behind sign-in; if MFA is enabled on the demo account, provide a current TOTP or disable MFA for review. Note that AI generation requires the backend to be deployed and reachable.

- [ ] **Step 2: Commit**

```bash
git add docs/APP_STORE.md
git commit -m "docs: add App Store listing metadata"
```

---

### Task 3: Submission checklist and README

**Files:**
- Create: `docs/SUBMISSION_CHECKLIST.md`
- Create: `README.md`

**Interfaces:**
- Produces: the pre-submission checklist and a project README.

- [ ] **Step 1: Write `docs/SUBMISSION_CHECKLIST.md`**

A checklist covering, in order:
1. Set `AppConfig.baseURL` to the deployed Render URL.
2. Backend: run the P5 Prisma migration, provision Apple IAP credentials (see `Nexgen_study/docs/APPLE_IAP_SETUP.md`), deploy.
3. App Store Connect: create the two auto-renewable subscriptions with matching product ids.
4. Confirm bundle id `com.W9464NC4J7.nexgenstudy` and team, or switch to the Corverxis team + `com.corverxis.nexgenstudy` if that is the shipping identity.
5. Replace the placeholder app icon with a Study-specific 1024×1024 if desired.
6. Provide a demo account (and handle MFA) in App Review notes.
7. Archive in Xcode (Product → Archive) and upload; the `.storekit` file does not ship.
8. Verify Sign in with Apple is NOT required because no third-party social login ships (guideline 4.8).
9. Verify in-app deletion works end to end (guideline 5.1.1(v)).

- [ ] **Step 2: Write `README.md`**

Cover: what the app is, the backend it talks to, the folder structure, how to build and test, the phase map (P0–P7 with status), and the known ceilings (Apple IAP provisioning, DOCX upload deferred, placeholder icon).

- [ ] **Step 3: Commit**

```bash
git add docs/SUBMISSION_CHECKLIST.md README.md
git commit -m "docs: add submission checklist and project README"
```

---

### Task 4: Final graph refresh

- [ ] **Step 1: Rebuild**

```bash
cd /Users/rishinandan/Documents/NexGen/NexGenStudy-IOS
graphify update .
```

`graphify-out/` is gitignored; nothing to commit.

---

## Phase exit criteria

P7 is complete when:

1. The home-screen name is "NexGen Study".
2. `xcodebuild test` passes and a Release-configuration build succeeds.
3. `docs/APP_STORE.md`, `docs/SUBMISSION_CHECKLIST.md`, and `README.md` exist and are complete.

**Known ceiling:** signing, archiving, and App Store upload are provisioned manual
steps outside this repo, as is the live backend + Apple IAP setup. Everything that
can be prepared in-repo is prepared and documented.

## Project complete

P0–P7 delivered. The app: authenticates (email/password + MFA + reset), renders
all 10 tools from a data catalog, generates against the Express API, shows
markdown output with an XAI panel, flip-deck flashcards, PDF/Word/PowerPoint
export, PDF/text file upload, offline saved outputs, StoreKit subscriptions with
server verification, a full settings screen with privacy/export/delete, and is
prepared for submission.
