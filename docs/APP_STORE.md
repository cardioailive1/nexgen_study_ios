# App Store Listing — NexGen Study

Corverxis Technologies Ltd · support@corverxis.com · Governing law: State of Delaware, USA

## Identity

| Field | Value |
|---|---|
| Name | NexGen Study |
| Subtitle (≤30) | AI study companion |
| Bundle ID | `com.W9464NC4J7.nexgenstudy` |
| Primary category | Education |
| Secondary category | Productivity |
| Age rating | 4+ (contains AI-generated text; no objectionable content) |
| Support URL | https://corverxis.com |
| Marketing URL | https://corverxis.com |
| Privacy Policy URL | https://corverxis.com/privacy |

## Promotional text (≤170)

Study smarter with an AI companion built for university. Notes, essays, flashcards,
STEM problem-solving, research support, and grounded document analysis — in one app.

## Description

NexGen Study is an AI academic companion for undergraduate, Master's, and PhD
students, powered by NexGen Ultra.

Ten study tools in one app:
- Study Notes — turn any reading into structured notes and concept maps
- Essay Writer — academic essays, critical analyses, comparisons, personal statements, proposals
- Lecture Summary — distil transcripts into revision-ready notes
- Research — literature reviews, argument maps, counterarguments, thesis statements
- Presentations — generate slide decks (export to PowerPoint)
- Flashcards — interactive flip decks using spaced-repetition principles
- Citations — Harvard, APA, MLA, Chicago, Oxford, Vancouver, IEEE
- NexGen Notebook — grounded analysis of documents you paste (Researcher plan)
- STEM — concept explainers, step-by-step problem solving, proofs, code, formula sheets
- Nursing & Medicine — clinical concepts, care plans, pharmacology, OSCE and NCLEX prep

Every answer includes an Explainable AI panel that shows how it was produced and
what to verify. Save outputs to read offline, and export to PDF, Word, or
PowerPoint. Attach a PDF or text file to fill any field.

Your account is protected with optional two-factor authentication. NexGen Study is
built to help you learn and write your own work — it is a study aid, not a
substitute for original scholarship.

Free 7-day trial. Scholar and Researcher subscriptions unlock unlimited generation
and premium tools.

## Keywords (≤100)

study,ai,notes,essay,flashcards,revision,research,citation,student,nursing,nclex,stem,exam,university

## In-app purchases

| Display name | Product ID | Type | Group |
|---|---|---|---|
| Scholar | `nexgen.study.scholar.monthly` | Auto-renewable, monthly | NexGen Study |
| Researcher | `nexgen.study.researcher.monthly` | Auto-renewable, monthly | NexGen Study |

The purchase flow shows the price, the standard auto-renewable terms, a functional
link to Apple's EULA, and the privacy policy. No external (Stripe) checkout is
opened in the app.

## Privacy nutrition labels

**Data linked to you**
- Contact info: email address, name (account creation).
- Usage data: number of generations, tool used (product analytics / plan limits).

**Data not collected / not retained**
- Prompt and output content is processed for the session and is not stored, per the
  privacy notice.

**Third parties data is shared with**
- Apple — payment processing (subscriptions).
- Anthropic / NexGen Ultra — AI generation; prompt text processed for the session, not retained.
- Render.com — cloud hosting (application logs).

Disclosed in-app via the AI-provider consent gate and the Privacy screen
(`GET /api/compliance/privacy-notice`).

## App Review notes

**A working demo account is REQUIRED — the entire app is behind sign-in.**

- Provide reviewer credentials: `email` + `password` for an account on the deployed
  backend.
- If the demo account has MFA enabled, either disable MFA for it or supply a current
  TOTP; otherwise the reviewer cannot pass the second factor.
- AI generation requires the Nexgen_study backend deployed and reachable at the URL
  in `AppConfig.baseURL`. Confirm it is live before submitting.
- Subscriptions verify server-side via `POST /api/subscriptions/apple-verify`; this
  route must be provisioned with Apple credentials (see
  `Nexgen_study/docs/APPLE_IAP_SETUP.md`) for the purchase flow to complete.
- Account deletion is available in Account → Delete Account (guideline 5.1.1(v)).
- No third-party social login ships, so Sign in with Apple is not required
  (guideline 4.8).
