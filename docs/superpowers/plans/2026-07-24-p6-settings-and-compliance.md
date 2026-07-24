# NexGenStudy-IOS — P6: Settings and Compliance Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the minimal Account tab with a full Settings screen: MFA enrolment and removal, the privacy disclosure, marketing-consent toggle, GDPR data export, and in-app account deletion (App Store guideline 5.1.1(v)).

**Architecture:** `ComplianceAPIService` covers the `/api/compliance/*` routes; `APIClient` gains a raw-`Data` send for the export download. `QRCodeGenerator` renders the MFA `otpauth` URL locally with CoreImage (no external image host, per spec §12). `MFASettingsViewModel` drives enrolment against the existing `AuthAPIService` MFA methods. `SettingsView` composes the sections and presents privacy, delete, and MFA as sheets.

**Tech Stack:** Swift 5, SwiftUI, iOS 17+, CoreImage (QR), XCTest.

## Global Constraints

- Deployment target 17.0, Swift 5.0, dev team `W9464NC4J7`, bundle id `com.W9464NC4J7.nexgenstudy`.
- No new dependencies. Foundation, SwiftUI, CoreImage, XCTest only.
- Project root `/Users/rishinandan/Documents/NexGen/NexGenStudy-IOS`. Filesystem-synchronised groups — **do not edit `project.pbxproj`.**
- Test/verify command:
  `xcodebuild test -project NexGenStudy.xcodeproj -scheme NexGenStudy -destination 'platform=iOS Simulator,name=iPhone 17 Pro'`
- Every file opens with a one-line `///` responsibility comment.
- Backend contracts (`src/api/routes/compliance.js`, `auth.js`, `users.js`):
  - `GET /api/compliance/privacy-notice` → `{ dataController, contact, governingLaw, lastUpdated, standards[], dataRetentionDays, rights[], thirdParties[{name,purpose,dataShared,policyUrl}] }` (no auth).
  - `POST /api/compliance/data-export` → a JSON attachment body (auth).
  - `POST /api/compliance/delete-account` → `{ message }` (auth); server anonymises immediately and schedules hard delete.
  - `PUT /api/compliance/consent` `{ marketing: Bool }` → `{ message }` (auth).
  - `POST /api/auth/mfa/setup` → `{ secret, otpauth_url }`; `POST /api/auth/mfa/verify` `{ code }` → `{ backupCodes[] }`; `POST /api/auth/mfa/disable` `{ code }` → `{ message }`.
- MFA enrolment renders the QR **locally** from `otpauth_url`; never call an external QR service.

---

### Task 1: Compliance API service

**Files:**
- Modify: `NexGenStudy/Networking/APIClient.swift` (add raw-data send)
- Create: `NexGenStudy/Networking/ComplianceAPIService.swift`
- Create: `NexGenStudy/Features/Privacy/Models/PrivacyNotice.swift`
- Test: `NexGenStudyTests/ComplianceAPIServiceTests.swift`

**Interfaces:**
- Consumes: `APIClientProtocol`, `APIEndpoints.Compliance`.
- Produces:
  - `APIClientProtocol` gains `func sendForData(_ endpoint: Endpoint) async throws -> Data`; `APIClient` implements it via `perform`.
  - `struct PrivacyNotice: Decodable, Equatable { dataController, contact, governingLaw, lastUpdated: String; standards, rights: [String]; thirdParties: [ThirdParty] }` with `struct ThirdParty: Decodable, Equatable, Identifiable { name, purpose, dataShared, policyUrl: String; var id: String { name } }`.
  - `protocol ComplianceServicing { func privacyNotice() async throws -> PrivacyNotice; func exportData() async throws -> Data; func deleteAccount() async throws; func setMarketingConsent(_:) async throws }`
  - `final class ComplianceAPIService: ComplianceServicing`.

- [ ] **Step 1: Write the failing test**

```swift
import XCTest
@testable import NexGenStudy

private final class ComplianceMockClient: APIClientProtocol {
    var json = ""
    var raw = Data()
    var error: Error?
    private(set) var paths: [String] = []
    private(set) var lastBody: Data?

    func send<T: Decodable>(_ endpoint: Endpoint, as type: T.Type) async throws -> T {
        paths.append(endpoint.path); lastBody = endpoint.body
        if let error { throw error }
        return try JSONDecoder().decode(T.self, from: Data(json.utf8))
    }
    func send(_ endpoint: Endpoint) async throws { paths.append(endpoint.path); lastBody = endpoint.body; if let error { throw error } }
    func sendForData(_ endpoint: Endpoint) async throws -> Data { paths.append(endpoint.path); if let error { throw error }; return raw }
}

final class ComplianceAPIServiceTests: XCTestCase {

    func testDecodesPrivacyNotice() async throws {
        let client = ComplianceMockClient()
        client.json = #"""
        {"dataController":"Corverxis","contact":"a@b.com","governingLaw":"Delaware",
         "lastUpdated":"2025-07-01","standards":["GDPR"],"dataRetentionDays":365,
         "rights":["Access"],
         "thirdParties":[{"name":"Stripe","purpose":"pay","dataShared":"email","policyUrl":"https://s"}]}
        """#
        let notice = try await ComplianceAPIService(client: client).privacyNotice()
        XCTAssertEqual(notice.dataController, "Corverxis")
        XCTAssertEqual(notice.thirdParties.first?.name, "Stripe")
        XCTAssertEqual(client.paths.first, APIEndpoints.Compliance.privacyNotice)
    }

    func testExportReturnsRawBytes() async throws {
        let client = ComplianceMockClient()
        client.raw = Data("{\"subject\":{}}".utf8)
        let data = try await ComplianceAPIService(client: client).exportData()
        XCTAssertEqual(data, Data("{\"subject\":{}}".utf8))
        XCTAssertEqual(client.paths.first, APIEndpoints.Compliance.dataExport)
    }

    func testDeleteAccountHitsTheRoute() async throws {
        let client = ComplianceMockClient()
        try await ComplianceAPIService(client: client).deleteAccount()
        XCTAssertEqual(client.paths.first, APIEndpoints.Compliance.deleteAccount)
    }

    func testConsentPostsTheFlag() async throws {
        let client = ComplianceMockClient()
        try await ComplianceAPIService(client: client).setMarketingConsent(true)
        let body = try XCTUnwrap(client.lastBody)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: Any])
        XCTAssertEqual(json["marketing"] as? Bool, true)
    }
}
```

- [ ] **Step 2: Run the test to verify it fails**

Expected: FAIL — `cannot find 'ComplianceAPIService' in scope` (and the mock won't satisfy `sendForData` until the protocol has it).

- [ ] **Step 3: Add `sendForData` to `APIClient`**

In `APIClientProtocol` add:

```swift
    func sendForData(_ endpoint: Endpoint) async throws -> Data
```

In `APIClient` add:

```swift
    func sendForData(_ endpoint: Endpoint) async throws -> Data {
        try await perform(endpoint, allowRefresh: true)
    }
```

- [ ] **Step 4: Write `PrivacyNotice.swift`**

```swift
import Foundation

/// The privacy disclosure served by `/api/compliance/privacy-notice`.
struct PrivacyNotice: Decodable, Equatable {
    let dataController: String
    let contact: String
    let governingLaw: String
    let lastUpdated: String
    let standards: [String]
    let rights: [String]
    let thirdParties: [ThirdParty]

    struct ThirdParty: Decodable, Equatable, Identifiable {
        let name: String
        let purpose: String
        let dataShared: String
        let policyUrl: String
        var id: String { name }
    }
}
```

- [ ] **Step 5: Write `ComplianceAPIService.swift`**

```swift
import Foundation

/// Calls against the `/api/compliance` router.
protocol ComplianceServicing {
    func privacyNotice() async throws -> PrivacyNotice
    func exportData() async throws -> Data
    func deleteAccount() async throws
    func setMarketingConsent(_ marketing: Bool) async throws
}

final class ComplianceAPIService: ComplianceServicing {
    private let client: APIClientProtocol

    init(client: APIClientProtocol = APIClient.shared) {
        self.client = client
    }

    func privacyNotice() async throws -> PrivacyNotice {
        try await client.send(Endpoint(path: APIEndpoints.Compliance.privacyNotice), as: PrivacyNotice.self)
    }

    func exportData() async throws -> Data {
        try await client.sendForData(Endpoint(path: APIEndpoints.Compliance.dataExport, method: .post))
    }

    func deleteAccount() async throws {
        try await client.send(Endpoint(path: APIEndpoints.Compliance.deleteAccount, method: .post))
    }

    func setMarketingConsent(_ marketing: Bool) async throws {
        struct Body: Encodable { let marketing: Bool }
        let endpoint = try Endpoint.json(APIEndpoints.Compliance.consent, .put, body: Body(marketing: marketing))
        try await client.send(endpoint)
    }
}
```

- [ ] **Step 6: Update existing mocks**

The `MockAPIClient` types in `AIAPIServiceTests`, `AuthAPIServiceTests`, and `APIClientTests`' stub must gain `sendForData` to satisfy the protocol. Add to each mock:

```swift
    func sendForData(_ endpoint: Endpoint) async throws -> Data { Data() }
```

(For `APIClientTests`, the real `APIClient` already implements it — no change there.)

- [ ] **Step 7: Run the tests to verify they pass**

Expected: all pass.

- [ ] **Step 8: Commit**

```bash
git add NexGenStudy/Networking NexGenStudy/Features/Privacy/Models NexGenStudyTests
git commit -m "feat: add compliance API service and raw-data send"
```

---

### Task 2: Local QR generator and MFA settings view model

**Files:**
- Create: `NexGenStudy/Core/Helpers/QRCodeGenerator.swift`
- Create: `NexGenStudy/Features/Settings/ViewModels/MFASettingsViewModel.swift`
- Test: `NexGenStudyTests/QRCodeGeneratorTests.swift`
- Test: `NexGenStudyTests/MFASettingsViewModelTests.swift`

**Interfaces:**
- Consumes: CoreImage, `AuthAPIServicing`.
- Produces:
  - `enum QRCodeGenerator { static func image(from string: String) -> UIImage? }` — CoreImage `CIQRCodeGenerator`, no network.
  - `@MainActor final class MFASettingsViewModel: ObservableObject` with `enum Stage { idle, enrolling, showingBackupCodes }`, `@Published private(set) var stage`, `@Published private(set) var secret, otpauthURL: String`, `@Published private(set) var backupCodes: [String]`, `@Published var code`, `@Published private(set) var errorMessage: String?`, `@Published private(set) var isBusy`, `func beginEnrolment() async`, `func confirmEnrolment() async`, `func disable() async -> Bool`, `init(service: AuthAPIServicing = AuthAPIService())`.

- [ ] **Step 1: Write the failing QR test**

```swift
import XCTest
@testable import NexGenStudy

final class QRCodeGeneratorTests: XCTestCase {
    func testProducesANonEmptyImageForAnOtpauthURL() {
        let image = QRCodeGenerator.image(from: "otpauth://totp/NexGen?secret=ABC123")
        XCTAssertNotNil(image)
        XCTAssertGreaterThan(image?.size.width ?? 0, 0)
    }

    func testEmptyStringStillReturnsAnImageOrNilNotCrash() {
        _ = QRCodeGenerator.image(from: "")   // must not crash
    }
}
```

- [ ] **Step 2: Write the failing MFA view-model test**

```swift
import XCTest
@testable import NexGenStudy

private final class MFAMockService: AuthAPIServicing {
    var setup = MFASetupResponse(secret: "SECRET", otpauthUrl: "otpauth://x")
    var verifyCodes = ["a", "b"]
    var verifyError: Error?
    var disableError: Error?
    private(set) var disabledWithCode: String?

    func register(email: String, password: String, fullName: String) async throws -> String { "u" }
    func login(email: String, password: String, mfaCode: String?) async throws -> LoginOutcome { .mfaRequired }
    func logout() async throws {}
    func forgotPassword(email: String) async throws {}
    func resetPassword(token: String, password: String) async throws {}
    func mfaSetup() async throws -> MFASetupResponse { setup }
    func mfaVerify(code: String) async throws -> [String] { if let verifyError { throw verifyError }; return verifyCodes }
    func mfaDisable(code: String) async throws { disabledWithCode = code; if let disableError { throw disableError } }
}

@MainActor
final class MFASettingsViewModelTests: XCTestCase {

    func testBeginEnrolmentLoadsSecretAndOtpauth() async {
        let vm = MFASettingsViewModel(service: MFAMockService())
        await vm.beginEnrolment()
        XCTAssertEqual(vm.secret, "SECRET")
        XCTAssertEqual(vm.otpauthURL, "otpauth://x")
        XCTAssertEqual(vm.stage, .enrolling)
    }

    func testConfirmEnrolmentShowsBackupCodes() async {
        let vm = MFASettingsViewModel(service: MFAMockService())
        await vm.beginEnrolment()
        vm.code = "123456"
        await vm.confirmEnrolment()
        XCTAssertEqual(vm.backupCodes, ["a", "b"])
        XCTAssertEqual(vm.stage, .showingBackupCodes)
    }

    func testConfirmEnrolmentSurfacesAnInvalidCode() async {
        let service = MFAMockService()
        service.verifyError = NetworkError.validation(["Invalid code."])
        let vm = MFASettingsViewModel(service: service)
        await vm.beginEnrolment()
        vm.code = "000000"
        await vm.confirmEnrolment()
        XCTAssertEqual(vm.errorMessage, "Invalid code.")
        XCTAssertEqual(vm.stage, .enrolling)
    }

    func testDisableSendsTheCode() async {
        let service = MFAMockService()
        let vm = MFASettingsViewModel(service: service)
        vm.code = "654321"
        let ok = await vm.disable()
        XCTAssertTrue(ok)
        XCTAssertEqual(service.disabledWithCode, "654321")
    }
}
```

- [ ] **Step 3: Run the tests to verify they fail**

Expected: FAIL — `cannot find 'QRCodeGenerator'` / `'MFASettingsViewModel'`.

- [ ] **Step 4: Write `QRCodeGenerator.swift`**

```swift
import UIKit
import CoreImage.CIFilterBuiltins

/// Renders a QR code locally from a string (e.g. an MFA otpauth URL), so MFA
/// enrolment needs no external QR image service.
enum QRCodeGenerator {
    static func image(from string: String) -> UIImage? {
        let context = CIContext()
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(string.utf8)
        filter.correctionLevel = "M"
        guard let output = filter.outputImage else { return nil }
        let scaled = output.transformed(by: CGAffineTransform(scaleX: 10, y: 10))
        guard let cg = context.createCGImage(scaled, from: scaled.extent) else { return nil }
        return UIImage(cgImage: cg)
    }
}
```

- [ ] **Step 5: Write `MFASettingsViewModel.swift`**

```swift
import Foundation

@MainActor
final class MFASettingsViewModel: ObservableObject {
    enum Stage: Equatable { case idle, enrolling, showingBackupCodes }

    @Published private(set) var stage: Stage = .idle
    @Published private(set) var secret = ""
    @Published private(set) var otpauthURL = ""
    @Published private(set) var backupCodes: [String] = []
    @Published var code = ""
    @Published private(set) var errorMessage: String?
    @Published private(set) var isBusy = false

    private let service: AuthAPIServicing

    init(service: AuthAPIServicing = AuthAPIService()) {
        self.service = service
    }

    func beginEnrolment() async {
        errorMessage = nil
        isBusy = true
        defer { isBusy = false }
        do {
            let response = try await service.mfaSetup()
            secret = response.secret
            otpauthURL = response.otpauthUrl
            stage = .enrolling
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? "Couldn't start MFA setup."
        }
    }

    func confirmEnrolment() async {
        errorMessage = nil
        isBusy = true
        defer { isBusy = false }
        do {
            backupCodes = try await service.mfaVerify(code: code)
            stage = .showingBackupCodes
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? "That code wasn't accepted."
        }
    }

    @discardableResult
    func disable() async -> Bool {
        errorMessage = nil
        isBusy = true
        defer { isBusy = false }
        do {
            try await service.mfaDisable(code: code)
            stage = .idle
            return true
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? "Couldn't disable MFA."
            return false
        }
    }
}
```

- [ ] **Step 6: Run the tests to verify they pass**

Expected: all pass.

- [ ] **Step 7: Commit**

```bash
git add NexGenStudy/Core/Helpers/QRCodeGenerator.swift NexGenStudy/Features/Settings/ViewModels/MFASettingsViewModel.swift NexGenStudyTests/QRCodeGeneratorTests.swift NexGenStudyTests/MFASettingsViewModelTests.swift
git commit -m "feat: add local QR generator and MFA settings view model"
```

---

### Task 3: MFA settings, privacy, and delete-account screens

**Files:**
- Create: `NexGenStudy/Features/Settings/Views/MFASettingsView.swift`
- Create: `NexGenStudy/Features/Privacy/Views/PrivacyPolicyView.swift`
- Create: `NexGenStudy/Features/Privacy/Views/DeleteAccountView.swift`

**Interfaces:**
- Consumes: `MFASettingsViewModel`, `QRCodeGenerator`, `ComplianceAPIService`, `AuthenticationManager`, design tokens.
- Produces:
  - `MFASettingsView(isEnabled: Bool)` — enrol (QR from `otpauthURL`, secret text, code field → backup codes) or disable (code field). On success calls `authManager.refreshCurrentUser()` and dismisses.
  - `PrivacyPolicyView()` — loads the notice, lists controller, governing law, rights, third parties.
  - `DeleteAccountView()` — typed-"DELETE" confirmation, calls `deleteAccount()` then `authManager.signOut()`.

No unit tests — logic is in Task 2's view model and Task 1's service.

- [ ] **Step 1: Write `MFASettingsView.swift`**

```swift
import SwiftUI

/// Enrol in or disable two-factor authentication.
struct MFASettingsView: View {
    let isEnabled: Bool

    @EnvironmentObject private var authManager: AuthenticationManager
    @StateObject private var viewModel = MFASettingsViewModel()
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Spacing.lg) {
                    if let error = viewModel.errorMessage { InlineErrorBanner(message: error) }

                    switch viewModel.stage {
                    case .idle:
                        isEnabled ? AnyView(disableSection) : AnyView(enableStart)
                    case .enrolling:
                        enrolSection
                    case .showingBackupCodes:
                        backupSection
                    }
                }
                .padding(Spacing.lg)
            }
            .background(AppColor.backgroundGradient.ignoresSafeArea())
            .navigationTitle("Two-Factor Auth")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Done") { dismiss() } } }
        }
    }

    private var enableStart: some View {
        VStack(spacing: Spacing.lg) {
            Text("Add a second layer of security with an authenticator app (Google Authenticator, Authy, 1Password).")
                .font(AppFont.callout())
                .foregroundStyle(AppColor.dim)
                .multilineTextAlignment(.center)
            PrimaryButton(title: "Enable MFA", isLoading: viewModel.isBusy) {
                Task { await viewModel.beginEnrolment() }
            }
        }
    }

    private var enrolSection: some View {
        VStack(spacing: Spacing.lg) {
            Text("Scan this with your authenticator app.")
                .font(AppFont.callout())
                .foregroundStyle(AppColor.dim)
            if let qr = QRCodeGenerator.image(from: viewModel.otpauthURL) {
                Image(uiImage: qr)
                    .interpolation(.none)
                    .resizable()
                    .frame(width: 200, height: 200)
                    .background(.white)
                    .clipShape(RoundedRectangle(cornerRadius: Radius.md))
            }
            VStack(spacing: Spacing.xs) {
                Text("Or enter this key manually:")
                    .font(AppFont.caption())
                    .foregroundStyle(AppColor.muted)
                Text(viewModel.secret)
                    .font(AppFont.mono())
                    .foregroundStyle(AppColor.accent)
                    .textSelection(.enabled)
            }
            CustomTextField(title: "6-digit code", placeholder: "000000", text: $viewModel.code, keyboard: .numberPad)
            PrimaryButton(title: "Confirm & Enable", isLoading: viewModel.isBusy,
                          isEnabled: viewModel.code.count == 6) {
                Task { await viewModel.confirmEnrolment() }
            }
        }
    }

    private var backupSection: some View {
        VStack(spacing: Spacing.lg) {
            Text("MFA is on. Save these backup codes somewhere safe — each works once if you lose your authenticator.")
                .font(AppFont.callout())
                .foregroundStyle(AppColor.dim)
                .multilineTextAlignment(.center)
            VStack(alignment: .leading, spacing: Spacing.xs) {
                ForEach(viewModel.backupCodes, id: \.self) { code in
                    Text(code).font(AppFont.mono()).foregroundStyle(AppColor.text)
                }
            }
            .padding(Spacing.lg)
            .frame(maxWidth: .infinity)
            .background(AppColor.surface)
            .clipShape(RoundedRectangle(cornerRadius: Radius.md))
            PrimaryButton(title: "Done") {
                Task { await authManager.refreshCurrentUser(); dismiss() }
            }
        }
    }

    private var disableSection: some View {
        VStack(spacing: Spacing.lg) {
            Text("Enter a current authenticator code to turn MFA off.")
                .font(AppFont.callout())
                .foregroundStyle(AppColor.dim)
                .multilineTextAlignment(.center)
            CustomTextField(title: "6-digit code", placeholder: "000000", text: $viewModel.code, keyboard: .numberPad)
            PrimaryButton(title: "Disable MFA", isLoading: viewModel.isBusy,
                          isEnabled: viewModel.code.count == 6) {
                Task { if await viewModel.disable() { await authManager.refreshCurrentUser(); dismiss() } }
            }
        }
    }
}
```

- [ ] **Step 2: Write `PrivacyPolicyView.swift`**

```swift
import SwiftUI

/// Renders the privacy disclosure from the backend (Apple guideline 5.1.1(i)).
struct PrivacyPolicyView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var notice: PrivacyNotice?
    @State private var errorMessage: String?

    private let service = ComplianceAPIService()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.lg) {
                    if let notice {
                        content(notice)
                    } else if let errorMessage {
                        InlineErrorBanner(message: errorMessage)
                    } else {
                        ProgressView().tint(AppColor.accent)
                    }
                }
                .padding(Spacing.lg)
            }
            .background(AppColor.backgroundGradient.ignoresSafeArea())
            .navigationTitle("Privacy")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Close") { dismiss() } } }
            .task { await load() }
        }
    }

    @ViewBuilder
    private func content(_ notice: PrivacyNotice) -> some View {
        section("Data Controller", notice.dataController)
        section("Contact", notice.contact)
        section("Governing Law", notice.governingLaw)
        section("Last Updated", notice.lastUpdated)

        Text("Your Rights").font(AppFont.headline()).foregroundStyle(AppColor.text)
        ForEach(notice.rights, id: \.self) { right in
            Text("• \(right)").font(AppFont.caption()).foregroundStyle(AppColor.dim)
        }

        Text("Data Shared With").font(AppFont.headline()).foregroundStyle(AppColor.text)
        ForEach(notice.thirdParties) { party in
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Text(party.name).font(AppFont.callout()).foregroundStyle(AppColor.text)
                Text("\(party.purpose) — \(party.dataShared)")
                    .font(AppFont.caption()).foregroundStyle(AppColor.muted)
            }
            .padding(Spacing.md)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppColor.surface)
            .clipShape(RoundedRectangle(cornerRadius: Radius.sm))
        }
    }

    private func section(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text(title.uppercased()).font(AppFont.caption()).foregroundStyle(AppColor.muted)
            Text(value).font(AppFont.callout()).foregroundStyle(AppColor.text)
        }
    }

    private func load() async {
        do { notice = try await service.privacyNotice() }
        catch { errorMessage = (error as? LocalizedError)?.errorDescription ?? "Couldn't load the privacy notice." }
    }
}
```

- [ ] **Step 3: Write `DeleteAccountView.swift`**

```swift
import SwiftUI

/// In-app account deletion (App Store guideline 5.1.1(v)).
struct DeleteAccountView: View {
    @EnvironmentObject private var authManager: AuthenticationManager
    @Environment(\.dismiss) private var dismiss

    @State private var confirmation = ""
    @State private var isDeleting = false
    @State private var errorMessage: String?

    private let service = ComplianceAPIService()

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: Spacing.lg) {
                Text("Delete your account")
                    .font(AppFont.title())
                    .foregroundStyle(AppColor.text)
                Text("This anonymises your data immediately and permanently removes it within 30 days. This cannot be undone.")
                    .font(AppFont.callout())
                    .foregroundStyle(AppColor.dim)

                if let errorMessage { InlineErrorBanner(message: errorMessage) }

                CustomTextField(title: "Type DELETE to confirm", placeholder: "DELETE", text: $confirmation)

                Button(role: .destructive) {
                    Task { await delete() }
                } label: {
                    HStack {
                        if isDeleting { ProgressView().tint(.white) }
                        Text("Delete Account").fontWeight(.bold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, Spacing.md)
                    .background(AppColor.danger)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: Radius.md))
                }
                .disabled(confirmation != "DELETE" || isDeleting)

                Button("Cancel") { dismiss() }
                    .font(AppFont.caption())
                    .foregroundStyle(AppColor.muted)
                    .frame(maxWidth: .infinity)

                Spacer()
            }
            .padding(Spacing.lg)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppColor.backgroundGradient.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func delete() async {
        errorMessage = nil
        isDeleting = true
        defer { isDeleting = false }
        do {
            try await service.deleteAccount()
            await authManager.signOut()
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? "Couldn't delete the account."
        }
    }
}
```

- [ ] **Step 4: Verify the project builds**

Run the test command. Expected: all tests pass.

- [ ] **Step 5: Commit**

```bash
git add NexGenStudy/Features/Settings/Views/MFASettingsView.swift NexGenStudy/Features/Privacy/Views
git commit -m "feat: add MFA settings, privacy policy and delete-account screens"
```

---

### Task 4: Full settings screen

**Files:**
- Create: `NexGenStudy/Features/Settings/Views/SettingsView.swift`
- Modify: `NexGenStudy/App/MainTabView.swift`
- Delete: `NexGenStudy/Features/Settings/Views/AccountView.swift`

**Interfaces:**
- Consumes: everything above, `ShareSheet`, `ComplianceAPIService`.
- Produces: `SettingsView` — profile header, subscription (plan + Upgrade for Trial), security (MFA row → `MFASettingsView`), data & privacy (marketing-consent toggle, privacy policy, export data via share sheet, delete account), about (version, links), sign out. `MainTabView`'s Account tab now hosts `SettingsView`.

- [ ] **Step 1: Write `SettingsView.swift`**

```swift
import SwiftUI

/// The Account tab: profile, subscription, security, privacy, and sign out.
struct SettingsView: View {
    @EnvironmentObject private var authManager: AuthenticationManager

    @State private var showMFA = false
    @State private var showUpgrade = false
    @State private var showPrivacy = false
    @State private var showDelete = false
    @State private var shareItem: ShareItem?
    @State private var marketingConsent = false
    @State private var exportError: String?

    private let compliance = ComplianceAPIService()

    var body: some View {
        NavigationStack {
            List {
                profileSection
                subscriptionSection
                securitySection
                privacySection
                aboutSection
                signOutSection
            }
            .scrollContentBackground(.hidden)
            .background(AppColor.backgroundGradient.ignoresSafeArea())
            .navigationTitle("Account")
            .sheet(isPresented: $showMFA) {
                MFASettingsView(isEnabled: authManager.currentUser?.mfaEnabled ?? false)
            }
            .sheet(isPresented: $showUpgrade) { UpgradeWallView(message: nil) }
            .sheet(isPresented: $showPrivacy) { PrivacyPolicyView() }
            .sheet(isPresented: $showDelete) { DeleteAccountView() }
            .sheet(item: $shareItem) { ShareSheet(items: [$0.url]) }
        }
    }

    private var profileSection: some View {
        Section {
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Text(authManager.currentUser?.fullName ?? "—")
                    .font(AppFont.headline()).foregroundStyle(AppColor.text)
                Text(authManager.currentUser?.email ?? "")
                    .font(AppFont.caption()).foregroundStyle(AppColor.muted)
            }
        }
        .listRowBackground(AppColor.surface)
    }

    private var subscriptionSection: some View {
        Section("Subscription") {
            HStack {
                Text("Plan")
                Spacer()
                Text(authManager.currentUser?.plan.displayName ?? "—").foregroundStyle(AppColor.accent)
            }
            if authManager.currentUser?.plan == .trial {
                Button { showUpgrade = true } label: {
                    Label("Upgrade", systemImage: "arrow.up.circle.fill").foregroundStyle(AppColor.accent)
                }
            }
        }
        .listRowBackground(AppColor.surface)
    }

    private var securitySection: some View {
        Section("Security") {
            Button { showMFA = true } label: {
                HStack {
                    Label("Two-Factor Authentication", systemImage: "lock.shield")
                    Spacer()
                    Text(authManager.currentUser?.mfaEnabled == true ? "On" : "Off")
                        .font(AppFont.caption())
                        .foregroundStyle(authManager.currentUser?.mfaEnabled == true ? AppColor.success : AppColor.muted)
                }
                .foregroundStyle(AppColor.text)
            }
        }
        .listRowBackground(AppColor.surface)
    }

    private var privacySection: some View {
        Section("Data & Privacy") {
            Toggle("Marketing emails", isOn: $marketingConsent)
                .tint(AppColor.accent)
                .onChange(of: marketingConsent) { _, newValue in
                    Task { try? await compliance.setMarketingConsent(newValue) }
                }
            Button { showPrivacy = true } label: {
                Label("Privacy Policy", systemImage: "hand.raised").foregroundStyle(AppColor.text)
            }
            Button { Task { await exportData() } } label: {
                Label("Export My Data", systemImage: "square.and.arrow.up").foregroundStyle(AppColor.text)
            }
            if let exportError {
                Text(exportError).font(AppFont.caption()).foregroundStyle(AppColor.danger)
            }
            Button(role: .destructive) { showDelete = true } label: {
                Label("Delete Account", systemImage: "trash")
            }
        }
        .listRowBackground(AppColor.surface)
    }

    private var aboutSection: some View {
        Section("About") {
            HStack { Text("Version"); Spacer(); Text("1.0.0").foregroundStyle(AppColor.muted) }
            Link(destination: URL(string: "https://corverxis.com")!) {
                Label("corverxis.com", systemImage: "globe").foregroundStyle(AppColor.text)
            }
        }
        .listRowBackground(AppColor.surface)
    }

    private var signOutSection: some View {
        Section {
            Button(role: .destructive) { Task { await authManager.signOut() } } label: {
                Label("Sign Out", systemImage: "rectangle.portrait.and.arrow.right")
            }
        }
        .listRowBackground(AppColor.surface)
    }

    private func exportData() async {
        exportError = nil
        do {
            let data = try await compliance.exportData()
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("nexgen-study-data-export.json")
            try data.write(to: url, options: .atomic)
            shareItem = ShareItem(url: url)
        } catch {
            exportError = (error as? LocalizedError)?.errorDescription ?? "Couldn't export your data."
        }
    }
}
```

- [ ] **Step 2: Point the Account tab at `SettingsView`**

In `MainTabView.swift`, replace `AccountView()` with `SettingsView()`.

- [ ] **Step 3: Delete `AccountView.swift`**

```bash
rm NexGenStudy/Features/Settings/Views/AccountView.swift
```

- [ ] **Step 4: Run the full suite**

Run the test command. Expected: all tests pass, project builds with `AccountView` removed.

- [ ] **Step 5: Manual smoke check**

Build and run. Account tab shows the full settings. Open MFA → the QR renders locally; Privacy Policy loads the disclosure; Export My Data produces a share sheet with a JSON file; Delete Account requires typing DELETE and signs out on success.

- [ ] **Step 6: Commit**

```bash
git add NexGenStudy/Features/Settings/Views/SettingsView.swift NexGenStudy/App/MainTabView.swift
git commit -m "feat: add full settings screen, replacing the minimal Account view"
```

---

### Task 5: Refresh the knowledge graph

- [ ] **Step 1: Rebuild**

```bash
cd /Users/rishinandan/Documents/NexGen/NexGenStudy-IOS
graphify update .
```

Expected: nodes include `ComplianceAPIService`, `MFASettingsViewModel`, `SettingsView`, `PrivacyPolicyView`, `DeleteAccountView`, `QRCodeGenerator`.

---

## Phase exit criteria

P6 is complete when:

1. `xcodebuild test` passes, including compliance-service, QR, and MFA-view-model tests.
2. Settings shows profile, plan, MFA state, privacy, and delete.
3. MFA enrolment renders a locally-generated QR (no external image host) and completes to backup codes.
4. Data export downloads a JSON file through the share sheet; account deletion requires typed confirmation and signs the user out.

## What comes next

- **P7** — app icon, launch/splash assets, Info.plist usage strings, App Store metadata, and submission prep.
