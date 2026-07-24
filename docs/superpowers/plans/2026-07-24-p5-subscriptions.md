# NexGenStudy-IOS — P5: Subscriptions Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Sell Scholar and Researcher subscriptions through StoreKit 2, verify each purchase server-side, and gate premium generations behind an upgrade wall. Stripe web checkout is never opened in-app (App Store guideline 3.1.1).

**Architecture:** `SubscriptionEntitlement` maps a StoreKit product id to a `Plan` (pure, tested). `SubscriptionManager` loads products, runs purchases, observes `Transaction.updates`, and posts the signed transaction to a new `POST /api/subscriptions/apple-verify` route that sets `User.plan`. `UpgradeWallView` is presented as a sheet when a generation returns a gated error, and from the Account tab.

**Tech Stack:** Swift 5, SwiftUI, iOS 17+, StoreKit 2, XCTest. Backend: Node/Express, Prisma, Apple's `app-store-server-library`.

## Global Constraints

- Deployment target 17.0, Swift 5.0, dev team `W9464NC4J7`, bundle id `com.W9464NC4J7.nexgenstudy`.
- No new iOS dependencies. Foundation, SwiftUI, StoreKit, XCTest only.
- Project root `/Users/rishinandan/Documents/NexGen/NexGenStudy-IOS`. Filesystem-synchronised groups — **do not edit `project.pbxproj`.** The `.storekit` scheme reference IS a scheme edit and is allowed.
- Test/verify command:
  `xcodebuild test -project NexGenStudy.xcodeproj -scheme NexGenStudy -destination 'platform=iOS Simulator,name=iPhone 17 Pro'`
- Product ids: `nexgen.study.scholar.monthly` (→ Scholar), `nexgen.study.researcher.monthly` (→ Researcher).
- **StoreKit purchase flow cannot be unit-tested** without a StoreKit test session; the testable logic (product-id → plan mapping, gated-error → wall) lives in pure types with tests. The purchase path is verified by compile + a manual sandbox check (flagged).
- **The backend route lives in the separate Nexgen_study repo.** It requires a Prisma migration and Apple App Store Connect credentials to function; it is written here and flagged for provisioning + deploy. It must **fail closed** — never grant a plan on an unverified transaction.

---

### Task 1: Subscription entitlement mapping

**Files:**
- Create: `NexGenStudy/Features/Subscription/Models/SubscriptionEntitlement.swift`
- Test: `NexGenStudyTests/SubscriptionEntitlementTests.swift`

**Interfaces:**
- Consumes: `Plan`.
- Produces:
  - `enum StudyProduct: String, CaseIterable { case scholar = "nexgen.study.scholar.monthly", researcher = "nexgen.study.researcher.monthly"; var plan: Plan; var displayName: String }`
  - `enum SubscriptionEntitlement { static func plan(forProductID: String) -> Plan?; static func highestPlan(fromProductIDs: [String]) -> Plan? }`

- [ ] **Step 1: Write the failing test**

```swift
import XCTest
@testable import NexGenStudy

final class SubscriptionEntitlementTests: XCTestCase {
    func testMapsProductIDsToPlans() {
        XCTAssertEqual(SubscriptionEntitlement.plan(forProductID: "nexgen.study.scholar.monthly"), .scholar)
        XCTAssertEqual(SubscriptionEntitlement.plan(forProductID: "nexgen.study.researcher.monthly"), .researcher)
        XCTAssertNil(SubscriptionEntitlement.plan(forProductID: "nope"))
    }

    func testHighestPlanPicksResearcherOverScholar() {
        let ids = ["nexgen.study.scholar.monthly", "nexgen.study.researcher.monthly"]
        XCTAssertEqual(SubscriptionEntitlement.highestPlan(fromProductIDs: ids), .researcher)
    }

    func testHighestPlanNilWhenNoneOwned() {
        XCTAssertNil(SubscriptionEntitlement.highestPlan(fromProductIDs: []))
    }

    func testStudyProductPlanAndName() {
        XCTAssertEqual(StudyProduct.scholar.plan, .scholar)
        XCTAssertEqual(StudyProduct.researcher.plan, .researcher)
        XCTAssertFalse(StudyProduct.scholar.displayName.isEmpty)
    }
}
```

- [ ] **Step 2: Run the test to verify it fails**

Expected: FAIL — `cannot find 'SubscriptionEntitlement' in scope`.

- [ ] **Step 3: Write `SubscriptionEntitlement.swift`**

```swift
import Foundation

/// The app's StoreKit products and the plan each unlocks.
enum StudyProduct: String, CaseIterable {
    case scholar    = "nexgen.study.scholar.monthly"
    case researcher = "nexgen.study.researcher.monthly"

    var plan: Plan {
        switch self {
        case .scholar:    return .scholar
        case .researcher: return .researcher
        }
    }

    var displayName: String { plan.displayName }
}

/// Maps StoreKit product ids to entitlement plans.
enum SubscriptionEntitlement {
    static func plan(forProductID id: String) -> Plan? {
        StudyProduct(rawValue: id)?.plan
    }

    /// The strongest plan among a set of owned product ids.
    static func highestPlan(fromProductIDs ids: [String]) -> Plan? {
        ids.compactMap { plan(forProductID: $0) }.max { $0.rank < $1.rank }
    }
}
```

- [ ] **Step 4: Run the tests to verify they pass**

Expected: all pass.

- [ ] **Step 5: Commit**

```bash
git add NexGenStudy/Features/Subscription NexGenStudyTests/SubscriptionEntitlementTests.swift
git commit -m "feat: add subscription product and entitlement mapping"
```

---

### Task 2: StoreKit products config and app config

**Files:**
- Create: `NexGenStudy/Products.storekit`
- Modify: `NexGenStudy/Constants/AppConfig.swift`
- Modify: `NexGenStudy.xcodeproj/xcshareddata/xcschemes/NexGenStudy.xcscheme`

**Interfaces:**
- Consumes: nothing.
- Produces: a local StoreKit config with the two subscription products (for simulator testing), `AppConfig.termsOfUseURL` and `AppConfig.subscriptionTerms` copy for the purchase flow, and the scheme wired to the `.storekit` file.

- [ ] **Step 1: Write `Products.storekit`**

```json
{
  "identifier" : "A1B2C3D4",
  "nonRenewingSubscriptions" : [],
  "products" : [],
  "settings" : { "_applicationInternalID" : "0", "_developerTeamID" : "W9464NC4J7" },
  "subscriptionGroups" : [
    {
      "id" : "21500001",
      "localizations" : [],
      "name" : "NexGen Study",
      "subscriptions" : [
        {
          "adHocOffers" : [], "codeOffers" : [],
          "displayPrice" : "5.99",
          "familyShareable" : false,
          "groupNumber" : 1,
          "internalID" : "21510001",
          "introductoryOffer" : null,
          "localizations" : [
            { "description" : "Unlimited AI outputs and all study tools.", "displayName" : "Scholar", "locale" : "en_US" }
          ],
          "productID" : "nexgen.study.scholar.monthly",
          "recurringSubscriptionPeriod" : "P1M",
          "referenceName" : "Scholar Monthly",
          "subscriptionGroupID" : "21500001",
          "type" : "RecurringSubscription"
        },
        {
          "adHocOffers" : [], "codeOffers" : [],
          "displayPrice" : "11.99",
          "familyShareable" : false,
          "groupNumber" : 2,
          "internalID" : "21510002",
          "introductoryOffer" : null,
          "localizations" : [
            { "description" : "Everything in Scholar plus NexGen Notebook and document analysis.", "displayName" : "Researcher", "locale" : "en_US" }
          ],
          "productID" : "nexgen.study.researcher.monthly",
          "recurringSubscriptionPeriod" : "P1M",
          "referenceName" : "Researcher Monthly",
          "subscriptionGroupID" : "21500001",
          "type" : "RecurringSubscription"
        }
      ]
    }
  ],
  "version" : { "major" : 3, "minor" : 0 }
}
```

- [ ] **Step 2: Add subscription copy to `AppConfig.swift`**

Append inside `enum AppConfig`:

```swift
    // MARK: - Subscriptions

    /// Apple's standard EULA, used for the required functional EULA link in the
    /// purchase flow (guideline 3.1.2(c)).
    static let termsOfUseURL = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!
    static let privacyPolicyURL = URL(string: "https://corverxis.com/privacy")!

    /// Standard auto-renewable subscription terms shown in the purchase flow.
    static let subscriptionTerms = "Payment is charged to your Apple Account at confirmation of purchase. Subscriptions renew automatically for the same price and period unless auto-renew is turned off at least 24 hours before the current period ends. Manage or cancel in your Apple Account settings."
```

- [ ] **Step 3: Wire the scheme to the StoreKit config**

In `NexGenStudy.xcodeproj/xcshareddata/xcschemes/NexGenStudy.xcscheme`, inside `<LaunchAction>` (after the `<BuildableProductRunnable>` block, before `</LaunchAction>`), add:

```xml
      <StoreKitConfigurationFileReference
         identifier = "../../NexGenStudy/Products.storekit">
      </StoreKitConfigurationFileReference>
```

- [ ] **Step 4: Verify the project builds**

Run the test command. Expected: all tests pass (the `.storekit` file is a resource; it does not affect the test run).

- [ ] **Step 5: Commit**

```bash
git add NexGenStudy/Products.storekit NexGenStudy/Constants/AppConfig.swift NexGenStudy.xcodeproj/xcshareddata/xcschemes/NexGenStudy.xcscheme
git commit -m "feat: add StoreKit products config and subscription copy"
```

---

### Task 3: Subscription manager

**Files:**
- Create: `NexGenStudy/Features/Subscription/SubscriptionManager.swift`
- Create: `NexGenStudy/Networking/SubscriptionAPIService.swift`
- Modify: `NexGenStudy/Core/DI/DIContainer.swift`

**Interfaces:**
- Consumes: StoreKit, `StudyProduct`, `SubscriptionEntitlement`, `APIClientProtocol`, `AuthenticationManager`.
- Produces:
  - `struct AppleVerifyRequest: Encodable { let signedTransaction: String }`
  - `protocol SubscriptionServicing { func verify(signedTransaction: String) async throws }`
  - `final class SubscriptionAPIService: SubscriptionServicing` posting to `APIEndpoints.Subscriptions.appleVerify`.
  - `@MainActor final class SubscriptionManager: ObservableObject` with `@Published private(set) var products: [Product]`, `@Published private(set) var purchaseError: String?`, `@Published private(set) var isPurchasing: Bool`, `func loadProducts() async`, `func purchase(_ product: Product) async -> Bool`, `func restore() async`, and a `Transaction.updates` listener started in `init` that verifies each transaction. On a verified purchase it calls the API then `authManager.refreshCurrentUser()`.

The StoreKit calls are thin; the plan-mapping logic they rely on is Task 1 (tested). No unit test here.

- [ ] **Step 1: Write `SubscriptionAPIService.swift`**

```swift
import Foundation

struct AppleVerifyRequest: Encodable {
    let signedTransaction: String
}

/// Posts a verified App Store transaction to the backend, which sets the plan.
protocol SubscriptionServicing {
    func verify(signedTransaction: String) async throws
}

final class SubscriptionAPIService: SubscriptionServicing {
    private let client: APIClientProtocol

    init(client: APIClientProtocol = APIClient.shared) {
        self.client = client
    }

    func verify(signedTransaction: String) async throws {
        let endpoint = try Endpoint.json(
            APIEndpoints.Subscriptions.appleVerify, .post,
            body: AppleVerifyRequest(signedTransaction: signedTransaction)
        )
        try await client.send(endpoint)
    }
}
```

- [ ] **Step 2: Write `SubscriptionManager.swift`**

```swift
import Foundation
import StoreKit

/// Owns StoreKit purchases: loads products, buys, restores, and verifies each
/// transaction with the backend which is the source of truth for the plan.
@MainActor
final class SubscriptionManager: ObservableObject {
    @Published private(set) var products: [Product] = []
    @Published private(set) var purchaseError: String?
    @Published private(set) var isPurchasing = false

    private let service: SubscriptionServicing
    private let onEntitlementChange: () async -> Void
    private var updatesTask: Task<Void, Never>?

    init(service: SubscriptionServicing = SubscriptionAPIService(),
         onEntitlementChange: @escaping () async -> Void) {
        self.service = service
        self.onEntitlementChange = onEntitlementChange
        updatesTask = Task { [weak self] in
            for await update in Transaction.updates {
                await self?.handle(update)
            }
        }
    }

    deinit { updatesTask?.cancel() }

    func loadProducts() async {
        do {
            products = try await Product.products(for: StudyProduct.allCases.map(\.rawValue))
                .sorted { $0.price < $1.price }
        } catch {
            purchaseError = "Couldn't load subscription options."
        }
    }

    @discardableResult
    func purchase(_ product: Product) async -> Bool {
        purchaseError = nil
        isPurchasing = true
        defer { isPurchasing = false }
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                await handle(verification)
                return true
            case .userCancelled, .pending:
                return false
            @unknown default:
                return false
            }
        } catch {
            purchaseError = "Purchase failed. Please try again."
            return false
        }
    }

    func restore() async {
        try? await AppStore.sync()
        for await entitlement in Transaction.currentEntitlements {
            await handle(entitlement)
        }
    }

    /// Verifies a StoreKit transaction, hands the signed payload to the backend,
    /// then refreshes the user so the new plan is reflected.
    private func handle(_ verification: VerificationResult<Transaction>) async {
        guard case .verified(let transaction) = verification else { return }
        do {
            try await service.verify(signedTransaction: verification.jwsRepresentation)
            await onEntitlementChange()
        } catch {
            purchaseError = (error as? LocalizedError)?.errorDescription
        }
        await transaction.finish()
    }
}
```

- [ ] **Step 3: Add to `DIContainer`**

```swift
    let subscriptions: SubscriptionManager

    private init() {
        authManager = AuthenticationManager()
        catalog = ToolCatalogStore()
        savedStore = SavedOutputStore()
        let auth = authManager
        subscriptions = SubscriptionManager(onEntitlementChange: { await auth.refreshCurrentUser() })
    }
```

(Declare `subscriptions` alongside the other `let`s.)

- [ ] **Step 4: Verify the project builds**

Run the test command. Expected: all tests pass, StoreKit types compile.

- [ ] **Step 5: Commit**

```bash
git add NexGenStudy/Features/Subscription/SubscriptionManager.swift NexGenStudy/Networking/SubscriptionAPIService.swift NexGenStudy/Core/DI/DIContainer.swift
git commit -m "feat: add StoreKit subscription manager with server verification"
```

---

### Task 4: Upgrade wall

**Files:**
- Create: `NexGenStudy/Features/Subscription/Views/UpgradeWallView.swift`
- Create: `NexGenStudy/Features/Subscription/Views/PlanCardView.swift`

**Interfaces:**
- Consumes: `SubscriptionManager`, `StudyProduct`, StoreKit `Product`, design tokens, `AppConfig`.
- Produces:
  - `PlanCardView(product: Product, isCurrent: Bool, action: () -> Void)`.
  - `UpgradeWallView(message: String?)` — loads products on appear, shows a card per product, a purchase button, Restore Purchases, and the required EULA + subscription-terms text. Presented as a sheet.

- [ ] **Step 1: Write `PlanCardView.swift`**

```swift
import SwiftUI
import StoreKit

/// One subscription option in the upgrade wall.
struct PlanCardView: View {
    let product: Product
    let isCurrent: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: Spacing.sm) {
                HStack {
                    Text(product.displayName)
                        .font(AppFont.headline())
                        .foregroundStyle(AppColor.text)
                    if isCurrent {
                        Text("CURRENT")
                            .font(AppFont.caption())
                            .foregroundStyle(AppColor.muted)
                    }
                    Spacer()
                    Text(product.displayPrice)
                        .font(AppFont.headline())
                        .foregroundStyle(AppColor.accent)
                }
                Text(product.description)
                    .font(AppFont.caption())
                    .foregroundStyle(AppColor.dim)
                    .multilineTextAlignment(.leading)
            }
            .padding(Spacing.lg)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppColor.surface)
            .clipShape(RoundedRectangle(cornerRadius: Radius.lg))
            .overlay(RoundedRectangle(cornerRadius: Radius.lg).stroke(AppColor.border, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .disabled(isCurrent)
        .opacity(isCurrent ? 0.6 : 1)
    }
}
```

- [ ] **Step 2: Write `UpgradeWallView.swift`**

```swift
import SwiftUI
import StoreKit

/// Subscription paywall, shown when a generation is gated or from Account.
struct UpgradeWallView: View {
    var message: String?

    @EnvironmentObject private var authManager: AuthenticationManager
    @EnvironmentObject private var subscriptions: SubscriptionManager
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Spacing.lg) {
                    if let message {
                        Text(message)
                            .font(AppFont.callout())
                            .foregroundStyle(AppColor.dim)
                            .multilineTextAlignment(.center)
                    }

                    ForEach(subscriptions.products, id: \.id) { product in
                        PlanCardView(product: product, isCurrent: isCurrent(product)) {
                            Task { await buy(product) }
                        }
                    }

                    if let error = subscriptions.purchaseError {
                        InlineErrorBanner(message: error)
                    }

                    Button("Restore Purchases") { Task { await subscriptions.restore() } }
                        .font(AppFont.caption())
                        .foregroundStyle(AppColor.accent)

                    legal
                }
                .padding(Spacing.lg)
            }
            .background(AppColor.backgroundGradient.ignoresSafeArea())
            .navigationTitle("Upgrade")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { Button("Close") { dismiss() } }
            }
            .task { await subscriptions.loadProducts() }
        }
    }

    private var legal: some View {
        VStack(spacing: Spacing.sm) {
            Text(AppConfig.subscriptionTerms)
                .font(AppFont.caption())
                .foregroundStyle(AppColor.muted)
                .multilineTextAlignment(.center)
            HStack(spacing: Spacing.lg) {
                Link("Terms of Use", destination: AppConfig.termsOfUseURL)
                Link("Privacy Policy", destination: AppConfig.privacyPolicyURL)
            }
            .font(AppFont.caption())
            .foregroundStyle(AppColor.accent)
        }
    }

    private func isCurrent(_ product: Product) -> Bool {
        guard let plan = authManager.currentUser?.plan,
              let productPlan = SubscriptionEntitlement.plan(forProductID: product.id) else { return false }
        return plan == productPlan
    }

    private func buy(_ product: Product) async {
        if await subscriptions.purchase(product) { dismiss() }
    }
}
```

- [ ] **Step 3: Verify the project builds**

Run the test command. Expected: all tests pass.

- [ ] **Step 4: Commit**

```bash
git add NexGenStudy/Features/Subscription/Views
git commit -m "feat: add upgrade wall and plan cards"
```

---

### Task 5: Present the wall on gated errors and from Account

**Files:**
- Modify: `NexGenStudy/Features/Tools/ViewModels/ToolFormViewModel.swift`
- Modify: `NexGenStudy/Features/Tools/Views/ToolFormView.swift`
- Modify: `NexGenStudy/Features/Settings/Views/AccountView.swift`
- Modify: `NexGenStudy/App/NexGenStudyApp.swift`
- Test: `NexGenStudyTests/ToolFormGateTests.swift`

**Interfaces:**
- Consumes: `SubscriptionManager` (into the environment), `NetworkError`.
- Produces: `ToolFormViewModel` gains `@Published var showUpgradeWall: Bool` set true when `generate` fails with `.upgradeRequired`/`.rateLimited`; `ToolFormView` presents `UpgradeWallView` as a sheet; `AccountView` gets an Upgrade button for non-paid users; the app injects `SubscriptionManager` into the environment.

- [ ] **Step 1: Write the failing test**

```swift
import XCTest
@testable import NexGenStudy

private final class GateAIService: AIServicing {
    var error: Error
    init(_ error: Error) { self.error = error }
    func generate(tool: String, subTool: String, prompt: String, system: String) async throws -> GenerationResult { throw error }
    func usage() async throws -> UsageSnapshot { UsageSnapshot(today: 0, total: 0, limit: 3, remaining: 0) }
}

@MainActor
final class ToolFormGateTests: XCTestCase {
    private func subTool() -> SubTool {
        let json = #"{"id":"s","label":"S","icon":"x","system":"SYS","promptTemplate":"{topic}","fields":[{"id":"topic","label":"T","type":"text"}]}"#
        return try! JSONDecoder().decode(SubTool.self, from: Data(json.utf8))
    }

    func testUpgradeRequiredRaisesTheWall() async {
        let vm = ToolFormViewModel(subTool: subTool(), service: GateAIService(NetworkError.upgradeRequired("x")))
        vm.values["topic"] = "a"
        await vm.generate(tool: "notebook")
        XCTAssertTrue(vm.showUpgradeWall)
        XCTAssertNil(vm.result)
    }

    func testRateLimitedRaisesTheWall() async {
        let vm = ToolFormViewModel(subTool: subTool(), service: GateAIService(NetworkError.rateLimited("x")))
        vm.values["topic"] = "a"
        await vm.generate(tool: "notes")
        XCTAssertTrue(vm.showUpgradeWall)
    }

    func testOtherErrorsDoNotRaiseTheWall() async {
        let vm = ToolFormViewModel(subTool: subTool(), service: GateAIService(NetworkError.server(status: 500, message: "boom")))
        vm.values["topic"] = "a"
        await vm.generate(tool: "notes")
        XCTAssertFalse(vm.showUpgradeWall)
        XCTAssertEqual(vm.errorMessage, "boom")
    }
}
```

- [ ] **Step 2: Run the test to verify it fails**

Expected: FAIL — `value of type 'ToolFormViewModel' has no member 'showUpgradeWall'`.

- [ ] **Step 3: Extend `ToolFormViewModel.generate`**

Add the published flag and set it on gated errors:

```swift
    @Published var showUpgradeWall = false
```

Replace the `catch` in `generate`:

```swift
        } catch {
            if let net = error as? NetworkError,
               case .upgradeRequired = net { showUpgradeWall = true }
            else if let net = error as? NetworkError,
               case .rateLimited = net { showUpgradeWall = true }
            else {
                errorMessage = (error as? LocalizedError)?.errorDescription
                    ?? "Generation failed. Please try again."
            }
        }
```

- [ ] **Step 4: Present the wall in `ToolFormView`**

Add to the `ScrollView` modifiers:

```swift
        .sheet(isPresented: $viewModel.showUpgradeWall) {
            UpgradeWallView(message: "This tool needs a higher plan, or you've hit today's limit.")
        }
```

- [ ] **Step 5: Add an Upgrade button to `AccountView`**

In the `Subscription` section, after the plan row:

```swift
                    if authManager.currentUser?.plan == .trial {
                        Button {
                            showUpgrade = true
                        } label: {
                            Label("Upgrade", systemImage: "arrow.up.circle.fill")
                                .foregroundStyle(AppColor.accent)
                        }
                    }
```

Add `@State private var showUpgrade = false` and a `.sheet(isPresented: $showUpgrade) { UpgradeWallView(message: nil) }` on the `List`.

- [ ] **Step 6: Inject `SubscriptionManager` into the environment**

In `NexGenStudyApp.swift`, add `.environmentObject(DIContainer.shared.subscriptions)` to `ContentView`.

- [ ] **Step 7: Run the tests to verify they pass**

Expected: all pass.

- [ ] **Step 8: Commit**

```bash
git add NexGenStudy/Features NexGenStudy/App/NexGenStudyApp.swift NexGenStudyTests/ToolFormGateTests.swift
git commit -m "feat: present the upgrade wall on gated errors and from Account"
```

---

### Task 6: Backend apple-verify route (Nexgen_study)

**Files (in `/Users/rishinandan/Documents/NexGen/Nexgen_study`):**
- Modify: `src/prisma/schema.prisma`
- Create: `src/api/routes/appleVerify.js` (or add to `subscriptions.js`)
- Modify: `src/api/routes/subscriptions.js`
- Create: `docs/APPLE_IAP_SETUP.md`

**This task is delivered as code in the separate backend repo. It requires a Prisma migration and Apple App Store Connect credentials to run, and is NOT exercised by the iOS test suite. It must fail closed.**

**Interfaces:**
- Produces: `POST /api/subscriptions/apple-verify` accepting `{ signedTransaction }`, verifying it with Apple's `app-store-server-library`, and on success upserting a `Subscription` and setting `User.plan`.

- [ ] **Step 1: Relax the Subscription schema for Apple purchases**

In `src/prisma/schema.prisma`, make the Stripe fields optional and add Apple fields:

```prisma
model Subscription {
  id                   String   @id @default(uuid())
  userId               String
  user                 User     @relation(fields: [userId], references: [id], onDelete: Cascade)
  provider             String   @default("STRIPE")   // STRIPE | APPLE
  stripeSubscriptionId String?  @unique
  stripePriceId        String?
  appleOriginalTransactionId String? @unique
  appleProductId       String?
  plan                 Plan
  status               SubscriptionStatus
  currentPeriodStart   DateTime
  currentPeriodEnd     DateTime
  cancelAtPeriodEnd    Boolean  @default(false)
  canceledAt           DateTime?
  createdAt            DateTime @default(now())
  updatedAt            DateTime @updatedAt

  @@index([userId])
  @@index([stripeSubscriptionId])
  @@index([appleOriginalTransactionId])
}
```

Then (run when deploying, documented, NOT run here):

```bash
npx prisma migrate dev --name apple_subscriptions
```

- [ ] **Step 2: Add the verify route**

Append to `src/api/routes/subscriptions.js`:

```js
const {
  AppStoreServerAPIClient, Environment, SignedDataVerifier,
} = require('@apple/app-store-server-library'); // add to package.json

const PRODUCT_PLAN = {
  'nexgen.study.scholar.monthly':    'SCHOLAR',
  'nexgen.study.researcher.monthly': 'RESEARCHER',
};

// ── POST /api/subscriptions/apple-verify ──────────────────────────
router.post('/apple-verify', requireAuth, async (req, res, next) => {
  try {
    const { signedTransaction } = req.body;
    if (!signedTransaction) return res.status(400).json({ error: 'Missing transaction.' });

    // Fail closed: without Apple credentials configured we NEVER grant a plan.
    if (!process.env.APPLE_BUNDLE_ID || !process.env.APPLE_ROOT_CERTS) {
      return res.status(503).json({ error: 'Purchase verification is not configured.' });
    }

    const verifier = new SignedDataVerifier(
      loadAppleRootCerts(),                       // Buffer[] from APPLE_ROOT_CERTS
      true,                                        // enableOnlineChecks
      process.env.NODE_ENV === 'production' ? Environment.PRODUCTION : Environment.SANDBOX,
      process.env.APPLE_BUNDLE_ID
    );

    // Throws if the signature/bundle/environment do not verify.
    const payload = await verifier.verifyAndDecodeTransaction(signedTransaction);

    const plan = PRODUCT_PLAN[payload.productId];
    if (!plan) return res.status(400).json({ error: 'Unknown product.' });
    if (payload.expiresDate && payload.expiresDate < Date.now()) {
      return res.status(400).json({ error: 'Subscription expired.' });
    }

    const prisma = req.prisma;
    await prisma.subscription.upsert({
      where:  { appleOriginalTransactionId: payload.originalTransactionId },
      update: { plan, status: 'ACTIVE', appleProductId: payload.productId,
                currentPeriodEnd: new Date(payload.expiresDate || Date.now()) },
      create: {
        userId: req.user.id, provider: 'APPLE',
        appleOriginalTransactionId: payload.originalTransactionId,
        appleProductId: payload.productId, plan, status: 'ACTIVE',
        currentPeriodStart: new Date(payload.purchaseDate || Date.now()),
        currentPeriodEnd:   new Date(payload.expiresDate  || Date.now()),
      },
    });
    await prisma.user.update({ where: { id: req.user.id }, data: { plan } });
    await auditLog(prisma, { userId: req.user.id, action: 'APPLE_SUBSCRIPTION_VERIFIED',
                             metadata: { plan, productId: payload.productId }, ipAddress: req.ip });

    res.json({ plan });
  } catch (err) {
    // Verification failure → do not grant anything.
    if (err.name === 'VerificationException') {
      return res.status(400).json({ error: 'Could not verify the purchase.' });
    }
    next(err);
  }
});

function loadAppleRootCerts() {
  // APPLE_ROOT_CERTS = base64 of Apple's AppleRootCA-G3.cer (and G2 if needed).
  return process.env.APPLE_ROOT_CERTS.split(',').map(b64 => Buffer.from(b64, 'base64'));
}
```

- [ ] **Step 3: Write `docs/APPLE_IAP_SETUP.md`**

Document the required setup: create the two auto-renewable subscriptions in App Store Connect with product ids `nexgen.study.scholar.monthly` / `nexgen.study.researcher.monthly`; generate an In-App Purchase key; set env vars `APPLE_BUNDLE_ID=com.W9464NC4J7.nexgenstudy`, `APPLE_ISSUER_ID`, `APPLE_KEY_ID`, `APPLE_PRIVATE_KEY`, `APPLE_ROOT_CERTS`; add `@apple/app-store-server-library` to `package.json`; run the Prisma migration; deploy.

- [ ] **Step 4: Commit (in the backend repo)**

```bash
cd /Users/rishinandan/Documents/NexGen/Nexgen_study
git add src/prisma/schema.prisma src/api/routes/subscriptions.js docs/APPLE_IAP_SETUP.md
git commit -m "feat: add Apple IAP verification route and schema" || echo "(commit skipped if not a git repo)"
```

---

### Task 7: Refresh the knowledge graph

- [ ] **Step 1: Rebuild**

```bash
cd /Users/rishinandan/Documents/NexGen/NexGenStudy-IOS
graphify update .
```

Expected: nodes include `SubscriptionManager`, `SubscriptionEntitlement`, `UpgradeWallView`. `graphify-out/` is gitignored; nothing to commit.

---

## Phase exit criteria

P5 is complete when:

1. `xcodebuild test` passes, including entitlement-mapping and gate tests.
2. The app compiles with StoreKit; the upgrade wall lists both products against the local `.storekit` config.
3. A gated generation (`403`/`429`) presents the upgrade wall; other errors do not.
4. The backend route and migration exist in Nexgen_study, fail closed without credentials, and are documented for provisioning.

**Known ceiling:** the live purchase → verify → plan-change round trip needs App Store Connect products, Apple credentials, the Prisma migration, and a sandbox account. Those are provisioning steps outside this repo; the code is in place and flagged.

## What comes next

- **P6** — full Settings (MFA management, privacy policy, AI consent, data export, delete account), replacing the minimal Account view.
- **P7** — assets, app icon, launch screen, App Store metadata, submission prep.
