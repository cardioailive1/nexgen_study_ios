# NexGen Study — iOS App
**Corverxis Technologies Ltd**

SwiftUI iOS app for NexGen Study. Requires iOS 17+, Xcode 15+.

## Setup

1. Open `NexGenStudy.xcodeproj` in Xcode
2. Set your Team in Signing & Capabilities
3. Update `baseURL` in `APIService.swift`:
   ```swift
   let baseURL = "https://nexgen-study.onrender.com"
   ```
4. Run on simulator or device

## Project Structure

```
NexGenStudy/
├── App/
│   ├── NexGenStudyApp.swift      — Entry point
│   └── AppState.swift            — Tool definitions & global state
├── Models/
│   └── Models.swift              — All data models
├── Services/
│   ├── APIService.swift          — Backend API client
│   ├── AuthManager.swift         — Auth state
│   ├── KeychainManager.swift     — Secure token storage
│   ├── StorageService.swift      — Offline output storage
│   └── PromptEngine.swift        — All system prompts
└── Views/
    ├── ContentView.swift         — Root navigation
    ├── Auth/AuthView.swift       — Sign up, sign in, MFA
    ├── Home/
    │   ├── MainTabView.swift     — Tab navigation
    │   ├── HomeView.swift        — Tool grid
    │   └── SavedView.swift       — Offline saved outputs
    ├── Tools/
    │   ├── ToolView.swift        — Main tool interface
    │   ├── ToolFormView.swift    — Dynamic input forms
    │   ├── OutputView.swift      — Generated output display
    │   └── FlashcardOutputView.swift — Flashcard deck
    ├── Settings/
    │   ├── SettingsView.swift    — Account, MFA, sign out
    │   └── UpgradeView.swift     — Subscription plans
    └── Shared/
        └── SharedComponents.swift — Theme, toast, hexagon logo
```

## Features
- ✅ All 9 tools (Notes, Essay, Lecture, Research, Slides, Flash, Citations, STEM, Notebook)
- ✅ Auth — sign up, sign in, sign out, password reset
- ✅ MFA — TOTP via Google Authenticator / Authy
- ✅ Offline — save outputs to device storage
- ✅ Subscriptions — Scholar $29/mo, Researcher $59/mo
- ✅ Explainable AI — collapsible XAI panel on every output
- ✅ Interactive flashcards — flip animations, swipe navigation
- ✅ Dark mode — Corverxis navy/ocean-blue theme

## Backend
All API calls go to `https://nexgen-study.onrender.com`. No API keys in the app.
Access token stored securely in Keychain. Auto-refresh on 401.

## App Store
Bundle ID: `com.corverxis.nexgenstudy`
Min iOS: 17.0
Supports iPhone + iPad

**Governing Law: State of Delaware, United States**
**support@corverxis.com**
