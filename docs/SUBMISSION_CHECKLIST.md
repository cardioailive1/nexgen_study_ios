# Submission Checklist — NexGen Study

Work top to bottom. Items marked **(provisioned)** happen outside this repo.

## Backend

- [ ] Set `AppConfig.baseURL` (`NexGenStudy/Constants/AppConfig.swift`) to the deployed Render URL.
- [ ] **(provisioned)** Run the P5 Prisma migration: `npx prisma migrate deploy` in Nexgen_study.
- [ ] **(provisioned)** Provision Apple IAP credentials and install `@apple/app-store-server-library` — see `Nexgen_study/docs/APPLE_IAP_SETUP.md`. Until done, `apple-verify` returns 503 and grants nothing (fails closed).
- [ ] **(provisioned)** Deploy the backend; confirm `GET /api/health` and `POST /api/ai/generate` respond.

## App Store Connect

- [ ] Create the two auto-renewable subscriptions with product ids `nexgen.study.scholar.monthly` and `nexgen.study.researcher.monthly` in one subscription group (see `docs/APP_STORE.md`).
- [ ] Fill the listing from `docs/APP_STORE.md` (name, subtitle, description, keywords, privacy labels).
- [ ] Add App Review notes including a **working demo account** and the MFA handling.

## Project

- [ ] Confirm bundle id `com.W9464NC4J7.nexgenstudy` and signing team, OR switch to the Corverxis team + `com.corverxis.nexgenstudy` if that is the shipping identity.
- [ ] Optional: replace `Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png` with a Study-specific 1024×1024 icon.
- [ ] `xcodebuild test` passes.
- [ ] Release build succeeds (`-configuration Release`).

## Compliance verification (do these on-device before submitting)

- [ ] Sign up, sign in, MFA challenge, and password reset all work against the live backend.
- [ ] A generation returns formatted output with the XAI panel; a `flash` output shows the flip deck.
- [ ] Export produces PDF / Word (and PowerPoint for `slides`) via the share sheet.
- [ ] A gated tool (Notebook on Trial, or the daily limit) presents the upgrade wall — never a Stripe web page.
- [ ] In-app **account deletion** works end to end (guideline 5.1.1(v)).
- [ ] Data export downloads a JSON file; privacy screen loads.

## Archive & upload — (provisioned)

- [ ] Product → Archive in Xcode, then upload. The `.storekit` file is a dev testing aid and does not ship in the archive.
- [ ] Submit for review with the demo account attached.
