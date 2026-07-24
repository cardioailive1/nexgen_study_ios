# NexGenStudy-IOS — P0/P1: Foundation and Authentication Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Stand up the NexGenStudy iOS app project and ship a working end-to-end authentication flow against the existing Nexgen_study Express API — sign up, sign in, MFA challenge, password reset, session restore, and token refresh.

**Architecture:** SwiftUI app, MVVM, dependency-injected through a `DIContainer` singleton, folder structure and networking layer ported from the sibling NexGenChat project. The Xcode project uses `objectVersion = 77` filesystem-synchronised groups, so files added on disk join the target automatically and `project.pbxproj` is never edited again after Task 1.

**Tech Stack:** Swift 5, SwiftUI, iOS 17.0+, XCTest, URLSession, Security.framework (Keychain). No third-party dependencies.

## Global Constraints

- Deployment target: `IPHONEOS_DEPLOYMENT_TARGET = 17.0`. Swift version `5.0`.
- Development team: `W9464NC4J7`. App bundle id `com.W9464NC4J7.nexgenstudy`, test bundle id `com.W9464NC4J7.nexgenstudy.tests`.
- Project root: `/Users/rishinandan/Documents/NexGen/NexGenStudy-IOS`. App sources under `NexGenStudy/`, tests under `NexGenStudyTests/`.
- No third-party dependencies. No SPM packages. Foundation, SwiftUI, Security, XCTest only.
- No API keys in the app. All AI calls go through the Express API.
- Dark colour scheme only: `.preferredColorScheme(.dark)`.
- Server password policy, enforced client-side identically: minimum 8 characters, must contain at least one lowercase letter, one uppercase letter, and one digit.
- Never write user passwords to the Keychain or to `UserDefaults`. Only the access token is persisted, in the Keychain.
- Every file starts with a one-line `///` doc comment describing its responsibility, matching NexGenChat house style.
- Reference project for ports: `/Users/rishinandan/Documents/NexGen/NexGen-IOS/NexGenChat`.
- Build/test command used throughout:
  `xcodebuild test -project NexGenStudy.xcodeproj -scheme NexGenStudy -destination 'platform=iOS Simulator,name=iPhone 16'`

---

### Task 1: Xcode project skeleton and test target

**Files:**
- Create: `NexGenStudy-IOS/NexGenStudy.xcodeproj/project.pbxproj`
- Create: `NexGenStudy-IOS/NexGenStudy.xcodeproj/xcshareddata/xcschemes/NexGenStudy.xcscheme`
- Create: `NexGenStudy-IOS/NexGenStudy/App/NexGenStudyApp.swift`
- Create: `NexGenStudy-IOS/NexGenStudy/Assets.xcassets/` (copied)
- Create: `NexGenStudy-IOS/NexGenStudy/Preview Content/Preview Assets.xcassets/Contents.json` (copied)
- Create: `NexGenStudy-IOS/NexGenStudyTests/SmokeTests.swift`
- Create: `NexGenStudy-IOS/.gitignore`

**Interfaces:**
- Consumes: nothing.
- Produces: a buildable `NexGenStudy` app target and a runnable `NexGenStudyTests` unit-test target. All later tasks add files under `NexGenStudy/` or `NexGenStudyTests/` and are picked up automatically by the synchronised root groups.

- [ ] **Step 1: Copy the reference project and rename**

```bash
cd /Users/rishinandan/Documents/NexGen/NexGenStudy-IOS
cp -R ../NexGen-IOS/NexGenChat.xcodeproj ./NexGenStudy.xcodeproj
mkdir -p NexGenStudy/App NexGenStudyTests
cp -R "../NexGen-IOS/NexGenChat/Assets.xcassets" NexGenStudy/
cp -R "../NexGen-IOS/NexGenChat/Preview Content" NexGenStudy/
cp ../NexGen-IOS/.gitignore ./.gitignore

# Drop per-user state copied along with the project
rm -rf NexGenStudy.xcodeproj/xcuserdata
rm -rf NexGenStudy.xcodeproj/project.xcworkspace/xcuserdata

# Rename the target everywhere
mv NexGenStudy.xcodeproj/xcshareddata/xcschemes/NexGenChat.xcscheme \
   NexGenStudy.xcodeproj/xcshareddata/xcschemes/NexGenStudy.xcscheme
sed -i '' 's/NexGenChat/NexGenStudy/g; s/nexgenchat/nexgenstudy/g' \
   NexGenStudy.xcodeproj/project.pbxproj \
   NexGenStudy.xcodeproj/xcshareddata/xcschemes/NexGenStudy.xcscheme
```

- [ ] **Step 2: Remove NexGenChat-specific build settings**

The copied config carries camera, photo-library, and location usage strings, and a StoreKit reference this app does not have yet. Remove them:

```bash
cd /Users/rishinandan/Documents/NexGen/NexGenStudy-IOS
sed -i '' '/INFOPLIST_KEY_NSCameraUsageDescription/d; /INFOPLIST_KEY_NSLocationWhenInUseUsageDescription/d; /INFOPLIST_KEY_NSPhotoLibraryUsageDescription/d' \
  NexGenStudy.xcodeproj/project.pbxproj
sed -i '' 's/MARKETING_VERSION = 1.3;/MARKETING_VERSION = 1.0;/; s/CURRENT_PROJECT_VERSION = 3;/CURRENT_PROJECT_VERSION = 1;/' \
  NexGenStudy.xcodeproj/project.pbxproj
```

Then delete the StoreKit block from the scheme — open `NexGenStudy.xcodeproj/xcshareddata/xcschemes/NexGenStudy.xcscheme` and remove these three lines from `<LaunchAction>`:

```xml
      <StoreKitConfigurationFileReference
         identifier = "../../NexGenStudy/Products.storekit">
      </StoreKitConfigurationFileReference>
```

- [ ] **Step 3: Add the unit test target to `project.pbxproj`**

Five edits to `NexGenStudy.xcodeproj/project.pbxproj`. Each inserts alongside the existing entry of the same kind.

In `PBXFileReference section`, after the `NexGenStudy.app` line:

```
		1A0000000000000000000010 /* NexGenStudyTests.xctest */ = {isa = PBXFileReference; explicitFileType = wrapper.cfbundle; includeInIndex = 0; path = NexGenStudyTests.xctest; sourceTree = BUILT_PRODUCTS_DIR; };
```

In `PBXFileSystemSynchronizedRootGroup section`, after the `NexGenStudy` group:

```
		1A0000000000000000000011 /* NexGenStudyTests */ = {
			isa = PBXFileSystemSynchronizedRootGroup;
			path = NexGenStudyTests;
			sourceTree = "<group>";
		};
```

In `PBXGroup section`, add `1A0000000000000000000011 /* NexGenStudyTests */,` to the main group's `children` (after the `NexGenStudy` entry), and add `1A0000000000000000000010 /* NexGenStudyTests.xctest */,` to the `Products` group's `children`.

Replace the whole `PBXNativeTarget section` closing so it contains both targets — append before `/* End PBXNativeTarget section */`:

```
		1A0000000000000000000012 /* NexGenStudyTests */ = {
			isa = PBXNativeTarget;
			buildConfigurationList = 1A0000000000000000000018 /* Build configuration list for PBXNativeTarget "NexGenStudyTests" */;
			buildPhases = (
				1A0000000000000000000013 /* Sources */,
				1A0000000000000000000014 /* Frameworks */,
				1A0000000000000000000015 /* Resources */,
			);
			buildRules = (
			);
			dependencies = (
				1A0000000000000000000016 /* PBXTargetDependency */,
			);
			fileSystemSynchronizedGroups = (
				1A0000000000000000000011 /* NexGenStudyTests */,
			);
			name = NexGenStudyTests;
			productName = NexGenStudyTests;
			productReference = 1A0000000000000000000010 /* NexGenStudyTests.xctest */;
			productType = "com.apple.product-type.bundle.unit-test";
		};
```

Add the three build phases — append to the matching sections:

```
		1A0000000000000000000013 /* Sources */ = {
			isa = PBXSourcesBuildPhase;
			buildActionMask = 2147483647;
			files = (
			);
			runOnlyForDeploymentPostprocessing = 0;
		};
```
```
		1A0000000000000000000014 /* Frameworks */ = {
			isa = PBXFrameworksBuildPhase;
			buildActionMask = 2147483647;
			files = (
			);
			runOnlyForDeploymentPostprocessing = 0;
		};
```
```
		1A0000000000000000000015 /* Resources */ = {
			isa = PBXResourcesBuildPhase;
			buildActionMask = 2147483647;
			files = (
			);
			runOnlyForDeploymentPostprocessing = 0;
		};
```

Add two brand-new sections immediately before `/* Begin PBXFileReference section */`:

```
/* Begin PBXContainerItemProxy section */
		1A0000000000000000000017 /* PBXContainerItemProxy */ = {
			isa = PBXContainerItemProxy;
			containerPortal = 1A0000000000000000000001 /* Project object */;
			proxyType = 1;
			remoteGlobalIDString = 1A0000000000000000000004;
			remoteInfo = NexGenStudy;
		};
/* End PBXContainerItemProxy section */

/* Begin PBXTargetDependency section */
		1A0000000000000000000016 /* PBXTargetDependency */ = {
			isa = PBXTargetDependency;
			target = 1A0000000000000000000004 /* NexGenStudy */;
			targetProxy = 1A0000000000000000000017 /* PBXContainerItemProxy */;
		};
/* End PBXTargetDependency section */
```

In `XCBuildConfiguration section`, append the two test configs:

```
		1A0000000000000000000019 /* Debug */ = {
			isa = XCBuildConfiguration;
			buildSettings = {
				BUNDLE_LOADER = "$(TEST_HOST)";
				CODE_SIGN_STYLE = Automatic;
				CURRENT_PROJECT_VERSION = 1;
				DEVELOPMENT_TEAM = W9464NC4J7;
				GENERATE_INFOPLIST_FILE = YES;
				IPHONEOS_DEPLOYMENT_TARGET = 17.0;
				MARKETING_VERSION = 1.0;
				PRODUCT_BUNDLE_IDENTIFIER = com.W9464NC4J7.nexgenstudy.tests;
				PRODUCT_NAME = "$(TARGET_NAME)";
				SWIFT_EMIT_LOC_STRINGS = NO;
				SWIFT_VERSION = 5.0;
				TARGETED_DEVICE_FAMILY = "1,2";
				TEST_HOST = "$(BUILT_PRODUCTS_DIR)/NexGenStudy.app/$(BUNDLE_EXECUTABLE_FOLDER_PATH)/NexGenStudy";
			};
			name = Debug;
		};
		1A000000000000000000001A /* Release */ = {
			isa = XCBuildConfiguration;
			buildSettings = {
				BUNDLE_LOADER = "$(TEST_HOST)";
				CODE_SIGN_STYLE = Automatic;
				CURRENT_PROJECT_VERSION = 1;
				DEVELOPMENT_TEAM = W9464NC4J7;
				GENERATE_INFOPLIST_FILE = YES;
				IPHONEOS_DEPLOYMENT_TARGET = 17.0;
				MARKETING_VERSION = 1.0;
				PRODUCT_BUNDLE_IDENTIFIER = com.W9464NC4J7.nexgenstudy.tests;
				PRODUCT_NAME = "$(TARGET_NAME)";
				SWIFT_EMIT_LOC_STRINGS = NO;
				SWIFT_VERSION = 5.0;
				TARGETED_DEVICE_FAMILY = "1,2";
				TEST_HOST = "$(BUILT_PRODUCTS_DIR)/NexGenStudy.app/$(BUNDLE_EXECUTABLE_FOLDER_PATH)/NexGenStudy";
			};
			name = Release;
		};
```

In `XCConfigurationList section`, append:

```
		1A0000000000000000000018 /* Build configuration list for PBXNativeTarget "NexGenStudyTests" */ = {
			isa = XCConfigurationList;
			buildConfigurations = (
				1A0000000000000000000019 /* Debug */,
				1A000000000000000000001A /* Release */,
			);
			defaultConfigurationIsVisible = 0;
			defaultConfigurationName = Release;
		};
```

Finally, in `PBXProject section`, add `1A0000000000000000000012 /* NexGenStudyTests */,` to `targets`, and add to `TargetAttributes`:

```
					1A0000000000000000000012 = {
						CreatedOnToolsVersion = 26.4;
						TestTargetID = 1A0000000000000000000004;
					};
```

- [ ] **Step 4: Register the test target in the scheme**

In `NexGenStudy.xcodeproj/xcshareddata/xcschemes/NexGenStudy.xcscheme`, replace the empty `<Testables>` element inside `<TestAction>` with:

```xml
      <Testables>
         <TestableReference
            skipped = "NO">
            <BuildableReference
               BuildableIdentifier = "primary"
               BlueprintIdentifier = "1A0000000000000000000012"
               BuildableName = "NexGenStudyTests.xctest"
               BlueprintName = "NexGenStudyTests"
               ReferencedContainer = "container:NexGenStudy.xcodeproj">
            </BuildableReference>
         </TestableReference>
      </Testables>
```

And add a second `<BuildActionEntry>` inside `<BuildActionEntries>`, after the existing app entry:

```xml
         <BuildActionEntry
            buildForTesting = "YES"
            buildForRunning = "NO"
            buildForProfiling = "NO"
            buildForArchiving = "NO"
            buildForAnalyzing = "NO">
            <BuildableReference
               BuildableIdentifier = "primary"
               BlueprintIdentifier = "1A0000000000000000000012"
               BuildableName = "NexGenStudyTests.xctest"
               BlueprintName = "NexGenStudyTests"
               ReferencedContainer = "container:NexGenStudy.xcodeproj">
            </BuildableReference>
         </BuildActionEntry>
```

- [ ] **Step 5: Write the minimal app entry point**

Create `NexGenStudy/App/NexGenStudyApp.swift`:

```swift
import SwiftUI

/// Application entry point. Wiring is added in Task 15.
@main
struct NexGenStudyApp: App {
    var body: some Scene {
        WindowGroup {
            Text("NexGen Study")
                .preferredColorScheme(.dark)
        }
    }
}
```

- [ ] **Step 6: Write the smoke test**

Create `NexGenStudyTests/SmokeTests.swift`:

```swift
import XCTest
@testable import NexGenStudy

final class SmokeTests: XCTestCase {
    func testTestTargetRuns() {
        XCTAssertTrue(true)
    }
}
```

- [ ] **Step 7: Run the test suite**

```bash
cd /Users/rishinandan/Documents/NexGen/NexGenStudy-IOS
xcodebuild test -project NexGenStudy.xcodeproj -scheme NexGenStudy \
  -destination 'platform=iOS Simulator,name=iPhone 16' 2>&1 | tail -20
```

Expected: `** TEST SUCCEEDED **` and `Executed 1 test, with 0 failures`.

If the destination name fails, list available simulators with `xcrun simctl list devices available` and substitute a present iPhone.

- [ ] **Step 8: Commit**

```bash
cd /Users/rishinandan/Documents/NexGen/NexGenStudy-IOS
git init
git add .
git commit -m "chore: scaffold NexGenStudy Xcode project with unit test target"
```

---

### Task 2: Design tokens

**Files:**
- Create: `NexGenStudy/DesignTokens/ColorPalette.swift`
- Create: `NexGenStudy/DesignTokens/Typography.swift`
- Create: `NexGenStudy/DesignTokens/Spacing.swift`
- Create: `NexGenStudy/DesignTokens/Radius.swift`
- Create: `NexGenStudy/Core/Extensions/Color+Extensions.swift`
- Test: `NexGenStudyTests/ColorPaletteTests.swift`

**Interfaces:**
- Consumes: nothing.
- Produces: `AppColor` (static `Color` and `LinearGradient` properties), `AppFont` (static `Font` factory methods), `Spacing` / `Radius` (static `CGFloat`s), and `Color.init(hex: UInt32, alpha: Double = 1)`.

- [ ] **Step 1: Write the failing test**

Create `NexGenStudyTests/ColorPaletteTests.swift`:

```swift
import SwiftUI
import XCTest
@testable import NexGenStudy

final class ColorPaletteTests: XCTestCase {
    func testHexInitProducesExpectedComponents() {
        let color = Color(hex: 0x00C8FF)
        let components = UIColor(color).cgColor.components ?? []
        XCTAssertEqual(components.count, 4)
        XCTAssertEqual(components[0], 0.0, accuracy: 0.01)
        XCTAssertEqual(components[1], 200.0 / 255.0, accuracy: 0.01)
        XCTAssertEqual(components[2], 1.0, accuracy: 0.01)
        XCTAssertEqual(components[3], 1.0, accuracy: 0.01)
    }

    func testHexInitAppliesAlpha() {
        let color = Color(hex: 0x00C8FF, alpha: 0.2)
        let alpha = UIColor(color).cgColor.alpha
        XCTAssertEqual(alpha, 0.2, accuracy: 0.01)
    }
}
```

- [ ] **Step 2: Run the test to verify it fails**

```bash
xcodebuild test -project NexGenStudy.xcodeproj -scheme NexGenStudy \
  -destination 'platform=iOS Simulator,name=iPhone 16' 2>&1 | tail -20
```

Expected: compile failure, `cannot find 'Color' in scope` is not it — the real error is `extra argument 'hex' in call` / no such initializer.

- [ ] **Step 3: Write `Color+Extensions.swift`**

```swift
import SwiftUI

/// Hex literal convenience initialiser, so the palette can be written the same
/// way the web app writes its CSS custom properties.
extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        self.init(
            .sRGB,
            red:   Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue:  Double(hex & 0xFF) / 255,
            opacity: alpha
        )
    }
}
```

- [ ] **Step 4: Write `ColorPalette.swift`**

Values are taken verbatim from the `:root` block of `Nexgen_study/src/frontend/public/index.html`.

```swift
import SwiftUI

/// Brand palette, mirroring the NexGen Study web app's CSS custom properties.
enum AppColor {
    // Surfaces
    static let background = Color(hex: 0x0F2645)
    static let surface    = Color(hex: 0x162E52)
    static let panel      = Color(hex: 0x1B3560)
    static let lift       = Color(hex: 0x1E3D6E)

    // Borders — accent at low alpha, as on the web
    static let border      = Color(hex: 0x00C8FF, alpha: 0.10)
    static let borderMid   = Color(hex: 0x00C8FF, alpha: 0.20)
    static let borderStrong = Color(hex: 0x00C8FF, alpha: 0.38)

    // Text
    static let text  = Color(hex: 0xE8F2FB)
    static let dim   = Color(hex: 0x9BC0D8)
    static let muted = Color(hex: 0x5A84A8)

    // Accent
    static let accent     = Color(hex: 0x00C8FF)
    static let accentSoft = Color(hex: 0x00C8FF, alpha: 0.12)

    // Status
    static let success = Color(hex: 0x00C896)
    static let warning = Color(hex: 0xFFB830)
    static let danger  = Color(hex: 0xFF5C5C)
    static let violet  = Color(hex: 0x9B79FF)

    /// Primary app background gradient.
    static let backgroundGradient = LinearGradient(
        colors: [Color(hex: 0x0F2645), Color(hex: 0x0A1B33)],
        startPoint: .top,
        endPoint: .bottom
    )

    /// Accent gradient used on primary calls to action.
    static let accentGradient = LinearGradient(
        colors: [Color(hex: 0x00C8FF), Color(hex: 0x0077B6)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}
```

- [ ] **Step 5: Copy the remaining three token files**

`Typography.swift`, `Spacing.swift`, and `Radius.swift` are used unchanged from the reference project:

```bash
cd /Users/rishinandan/Documents/NexGen/NexGenStudy-IOS
cp ../NexGen-IOS/NexGenChat/DesignTokens/Typography.swift NexGenStudy/DesignTokens/
cp ../NexGen-IOS/NexGenChat/DesignTokens/Spacing.swift    NexGenStudy/DesignTokens/
cp ../NexGen-IOS/NexGenChat/DesignTokens/Radius.swift     NexGenStudy/DesignTokens/
```

- [ ] **Step 6: Run the tests to verify they pass**

```bash
xcodebuild test -project NexGenStudy.xcodeproj -scheme NexGenStudy \
  -destination 'platform=iOS Simulator,name=iPhone 16' 2>&1 | tail -20
```

Expected: `Executed 3 tests, with 0 failures`.

- [ ] **Step 7: Commit**

```bash
git add NexGenStudy/DesignTokens NexGenStudy/Core NexGenStudyTests/ColorPaletteTests.swift
git commit -m "feat: add design tokens ported from the web app palette"
```

---

### Task 3: Configuration constants

**Files:**
- Create: `NexGenStudy/Constants/AppConfig.swift`
- Create: `NexGenStudy/Constants/AppConstants.swift`
- Create: `NexGenStudy/Constants/APIEndpoints.swift`
- Test: `NexGenStudyTests/APIEndpointsTests.swift`

**Interfaces:**
- Consumes: nothing.
- Produces: `AppConfig.baseURL: URL`, `AppConfig.requestTimeout: TimeInterval`, `AppConfig.networkLoggingEnabled: Bool`, `AppConfig.maxPromptCharacters: Int`, `AppConfig.maxSystemCharacters: Int`, `AppConstants.Keychain.accessToken: String`, and the `APIEndpoints` path constants used by every service.

- [ ] **Step 1: Write the failing test**

Create `NexGenStudyTests/APIEndpointsTests.swift`:

```swift
import XCTest
@testable import NexGenStudy

final class APIEndpointsTests: XCTestCase {
    func testAuthPathsMatchTheServerRoutes() {
        XCTAssertEqual(APIEndpoints.Auth.register, "api/auth/register")
        XCTAssertEqual(APIEndpoints.Auth.login, "api/auth/login")
        XCTAssertEqual(APIEndpoints.Auth.refresh, "api/auth/refresh")
        XCTAssertEqual(APIEndpoints.Auth.logout, "api/auth/logout")
        XCTAssertEqual(APIEndpoints.Auth.forgotPassword, "api/auth/forgot-password")
        XCTAssertEqual(APIEndpoints.Auth.resetPassword, "api/auth/reset-password")
    }

    func testServerInputCapsMatchExpressValidators() {
        XCTAssertEqual(AppConfig.maxPromptCharacters, 20_000)
        XCTAssertEqual(AppConfig.maxSystemCharacters, 8_000)
    }
}
```

- [ ] **Step 2: Run the test to verify it fails**

```bash
xcodebuild test -project NexGenStudy.xcodeproj -scheme NexGenStudy \
  -destination 'platform=iOS Simulator,name=iPhone 16' 2>&1 | tail -20
```

Expected: FAIL — `cannot find 'APIEndpoints' in scope`.

- [ ] **Step 3: Write `AppConfig.swift`**

```swift
import Foundation

/// Environment-level configuration. `baseURL` is the only value expected to
/// differ between build configurations.
enum AppConfig {
    /// Nexgen_study Express API. Replace with the deployed Render URL.
    static let baseURL = URL(string: "https://nexgen-study.onrender.com")!

    /// Request timeout in seconds.
    static let requestTimeout: TimeInterval = 60

    /// Console logging of network traffic. Debug builds only.
    #if DEBUG
    static let networkLoggingEnabled = true
    #else
    static let networkLoggingEnabled = false
    #endif

    // MARK: - Server-side input caps
    // Mirrors the express-validator rules in src/api/routes/ai.js. Validated
    // client-side so an over-long input fails inline instead of as a 400.

    static let maxPromptCharacters = 20_000
    static let maxSystemCharacters = 8_000
    static let maxSubToolCharacters = 50

    // MARK: - Password policy
    // Mirrors the register/reset validators in src/api/routes/auth.js.

    static let minPasswordLength = 8
    static let passwordHint = "At least 8 characters, with an uppercase letter, a lowercase letter and a number."
}
```

- [ ] **Step 4: Write `AppConstants.swift`**

```swift
import Foundation

/// Stable string keys used across the app.
enum AppConstants {
    enum Keychain {
        static let service = "com.W9464NC4J7.nexgenstudy"
        static let accessToken = "access_token"
    }

    enum Defaults {
        static let hasAcceptedAIConsent = "hasAcceptedAIConsent"
    }
}
```

- [ ] **Step 5: Write `APIEndpoints.swift`**

Paths are relative — `Endpoint` appends them to `AppConfig.baseURL`, so no leading slash.

```swift
import Foundation

/// Every server path the app talks to, grouped by the Express router that owns it.
enum APIEndpoints {
    enum Auth {
        static let register       = "api/auth/register"
        static let login          = "api/auth/login"
        static let refresh        = "api/auth/refresh"
        static let logout         = "api/auth/logout"
        static let forgotPassword = "api/auth/forgot-password"
        static let resetPassword  = "api/auth/reset-password"
        static let mfaSetup       = "api/auth/mfa/setup"
        static let mfaVerify      = "api/auth/mfa/verify"
        static let mfaDisable     = "api/auth/mfa/disable"
    }

    enum Users {
        static let me         = "api/users/me"
        static let mePassword = "api/users/me/password"
    }

    enum AI {
        static let generate = "api/ai/generate"
        static let usage    = "api/ai/usage"
    }

    enum Subscriptions {
        static let status      = "api/subscriptions/status"
        static let appleVerify = "api/subscriptions/apple-verify"
    }

    enum Compliance {
        static let privacyNotice = "api/compliance/privacy-notice"
        static let dataExport    = "api/compliance/data-export"
        static let deleteAccount = "api/compliance/delete-account"
        static let consent       = "api/compliance/consent"
        static let auditLog      = "api/compliance/audit-log"
    }
}
```

- [ ] **Step 6: Run the tests to verify they pass**

```bash
xcodebuild test -project NexGenStudy.xcodeproj -scheme NexGenStudy \
  -destination 'platform=iOS Simulator,name=iPhone 16' 2>&1 | tail -20
```

Expected: `Executed 5 tests, with 0 failures`.

- [ ] **Step 7: Commit**

```bash
git add NexGenStudy/Constants NexGenStudyTests/APIEndpointsTests.swift
git commit -m "feat: add app configuration and API endpoint constants"
```

---

### Task 4: Networking primitives

**Files:**
- Create: `NexGenStudy/Networking/HTTPMethod.swift`
- Create: `NexGenStudy/Networking/NetworkError.swift`
- Create: `NexGenStudy/Networking/Endpoint.swift`
- Test: `NexGenStudyTests/EndpointTests.swift`

**Interfaces:**
- Consumes: `AppConfig.baseURL`, `AppConfig.requestTimeout`.
- Produces:
  - `enum HTTPMethod: String { case get, post, put, patch, delete }` (uppercase raw values)
  - `enum NetworkError: LocalizedError, Equatable` with cases `invalidURL`, `invalidResponse`, `unauthorized`, `locked(String?)`, `upgradeRequired(String?)`, `rateLimited(String?)`, `validation([String])`, `server(status: Int, message: String?)`, `decoding`, `transport(String)`, `unknown`
  - `struct Endpoint { let path: String; var method: HTTPMethod; var queryItems: [URLQueryItem]; var headers: [String: String]; var body: Data?; func urlRequest() throws -> URLRequest }`
  - `Endpoint.json(_ path: String, _ method: HTTPMethod, body: Encodable?) throws -> Endpoint`

- [ ] **Step 1: Write the failing test**

Create `NexGenStudyTests/EndpointTests.swift`:

```swift
import XCTest
@testable import NexGenStudy

final class EndpointTests: XCTestCase {
    func testURLRequestResolvesAgainstBaseURL() throws {
        let endpoint = Endpoint(path: APIEndpoints.Auth.login, method: .post)
        let request = try endpoint.urlRequest()
        XCTAssertEqual(request.url?.absoluteString,
                       AppConfig.baseURL.absoluteString + "/api/auth/login")
        XCTAssertEqual(request.httpMethod, "POST")
        XCTAssertEqual(request.value(forHTTPHeaderField: "Content-Type"), "application/json")
    }

    func testJSONFactoryEncodesBody() throws {
        struct Payload: Encodable { let email: String }
        let endpoint = try Endpoint.json(APIEndpoints.Auth.login, .post,
                                         body: Payload(email: "a@b.com"))
        let request = try endpoint.urlRequest()
        let decoded = try XCTUnwrap(request.httpBody)
        let text = String(data: decoded, encoding: .utf8)
        XCTAssertEqual(text, #"{"email":"a@b.com"}"#)
    }

    func testCustomHeadersAreApplied() throws {
        var endpoint = Endpoint(path: APIEndpoints.Users.me)
        endpoint.headers["Authorization"] = "Bearer abc"
        let request = try endpoint.urlRequest()
        XCTAssertEqual(request.value(forHTTPHeaderField: "Authorization"), "Bearer abc")
    }
}
```

- [ ] **Step 2: Run the test to verify it fails**

```bash
xcodebuild test -project NexGenStudy.xcodeproj -scheme NexGenStudy \
  -destination 'platform=iOS Simulator,name=iPhone 16' 2>&1 | tail -20
```

Expected: FAIL — `cannot find 'Endpoint' in scope`.

- [ ] **Step 3: Write `HTTPMethod.swift`**

```swift
import Foundation

/// HTTP verbs used by the API.
enum HTTPMethod: String {
    case get    = "GET"
    case post   = "POST"
    case put    = "PUT"
    case patch  = "PATCH"
    case delete = "DELETE"
}
```

- [ ] **Step 4: Write `NetworkError.swift`**

The extra cases beyond the NexGenChat original exist because the Express API uses `423` for account lockout, `403` for plan gating and `429` for the daily generation limit, and each drives a different UI response.

```swift
import Foundation

/// Errors surfaced by the networking layer, mapped to user-facing messages.
enum NetworkError: LocalizedError, Equatable {
    case invalidURL
    case invalidResponse
    case unauthorized
    case locked(String?)             // 423 — account lockout after 5 failed logins
    case upgradeRequired(String?)    // 403 — plan gate or expired trial
    case rateLimited(String?)        // 429 — daily generation limit
    case validation([String])        // 400 — express-validator field errors
    case server(status: Int, message: String?)
    case decoding
    case transport(String)
    case unknown

    var errorDescription: String? {
        switch self {
        case .invalidURL:            return "The request address was invalid."
        case .invalidResponse:       return "The server returned an unexpected response."
        case .unauthorized:          return "Your session has expired. Please sign in again."
        case .locked(let m):         return m ?? "Account temporarily locked. Please try again later."
        case .upgradeRequired(let m): return m ?? "Please upgrade your plan to use this feature."
        case .rateLimited(let m):    return m ?? "Daily generation limit reached."
        case .validation(let m):     return m.first ?? "Please check the details you entered."
        case .server(_, let m):      return m ?? "The server ran into a problem."
        case .decoding:              return "We couldn't read the server response."
        case .transport(let m):      return m
        case .unknown:               return "Something went wrong. Please try again."
        }
    }
}
```

- [ ] **Step 5: Write `Endpoint.swift`**

```swift
import Foundation

/// A single API endpoint description, resolved against `AppConfig.baseURL`.
struct Endpoint {
    let path: String
    var method: HTTPMethod = .get
    var queryItems: [URLQueryItem] = []
    var headers: [String: String] = [:]
    var body: Data? = nil

    func urlRequest() throws -> URLRequest {
        var components = URLComponents(
            url: AppConfig.baseURL.appendingPathComponent(path),
            resolvingAgainstBaseURL: false
        )
        if !queryItems.isEmpty { components?.queryItems = queryItems }

        guard let url = components?.url else { throw NetworkError.invalidURL }

        var request = URLRequest(url: url, timeoutInterval: AppConfig.requestTimeout)
        request.httpMethod = method.rawValue
        request.httpBody = body
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        headers.forEach { request.setValue($0.value, forHTTPHeaderField: $0.key) }
        return request
    }

    /// Builds a JSON endpoint. Encoding uses no key strategy — the server's
    /// field names are already camelCase (`fullName`, `mfaCode`, `accessToken`).
    static func json(_ path: String, _ method: HTTPMethod, body: (any Encodable)? = nil) throws -> Endpoint {
        var endpoint = Endpoint(path: path, method: method)
        if let body {
            let encoder = JSONEncoder()
            endpoint.body = try encoder.encode(body)
        }
        return endpoint
    }
}
```

- [ ] **Step 6: Run the tests to verify they pass**

```bash
xcodebuild test -project NexGenStudy.xcodeproj -scheme NexGenStudy \
  -destination 'platform=iOS Simulator,name=iPhone 16' 2>&1 | tail -20
```

Expected: `Executed 8 tests, with 0 failures`.

- [ ] **Step 7: Commit**

```bash
git add NexGenStudy/Networking NexGenStudyTests/EndpointTests.swift
git commit -m "feat: add HTTP method, endpoint builder and network error types"
```

---

### Task 5: Keychain-backed token store

**Files:**
- Create: `NexGenStudy/Core/Helpers/KeychainHelper.swift`
- Test: `NexGenStudyTests/KeychainHelperTests.swift`

**Interfaces:**
- Consumes: `AppConstants.Keychain.service`.
- Produces: `final class KeychainHelper { static let standard: KeychainHelper; init(service: String); func save(_ value: String, for key: String); func read(_ key: String) -> String?; func delete(_ key: String) }`

- [ ] **Step 1: Write the failing test**

Create `NexGenStudyTests/KeychainHelperTests.swift`:

```swift
import XCTest
@testable import NexGenStudy

final class KeychainHelperTests: XCTestCase {
    private let helper = KeychainHelper(service: "com.W9464NC4J7.nexgenstudy.tests.keychain")
    private let key = "unit-test-token"

    override func tearDown() {
        helper.delete(key)
        super.tearDown()
    }

    func testSaveThenReadRoundTrips() {
        helper.save("token-abc", for: key)
        XCTAssertEqual(helper.read(key), "token-abc")
    }

    func testSaveOverwritesExistingValue() {
        helper.save("first", for: key)
        helper.save("second", for: key)
        XCTAssertEqual(helper.read(key), "second")
    }

    func testDeleteRemovesValue() {
        helper.save("token-abc", for: key)
        helper.delete(key)
        XCTAssertNil(helper.read(key))
    }

    func testReadingMissingKeyReturnsNil() {
        XCTAssertNil(helper.read("no-such-key"))
    }
}
```

- [ ] **Step 2: Run the test to verify it fails**

```bash
xcodebuild test -project NexGenStudy.xcodeproj -scheme NexGenStudy \
  -destination 'platform=iOS Simulator,name=iPhone 16' 2>&1 | tail -20
```

Expected: FAIL — `cannot find 'KeychainHelper' in scope`.

- [ ] **Step 3: Write the implementation**

```swift
import Foundation
import Security

/// Stores small secrets (the access token) in the Keychain, scoped to one service.
final class KeychainHelper {
    static let standard = KeychainHelper(service: AppConstants.Keychain.service)

    private let service: String

    init(service: String) {
        self.service = service
    }

    func save(_ value: String, for key: String) {
        guard let data = value.data(using: .utf8) else { return }
        delete(key)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock,
        ]
        SecItemAdd(query as CFDictionary, nil)
    }

    func read(_ key: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    func delete(_ key: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
        ]
        SecItemDelete(query as CFDictionary)
    }
}
```

- [ ] **Step 4: Run the tests to verify they pass**

```bash
xcodebuild test -project NexGenStudy.xcodeproj -scheme NexGenStudy \
  -destination 'platform=iOS Simulator,name=iPhone 16' 2>&1 | tail -20
```

Expected: `Executed 12 tests, with 0 failures`.

- [ ] **Step 5: Commit**

```bash
git add NexGenStudy/Core/Helpers NexGenStudyTests/KeychainHelperTests.swift
git commit -m "feat: add Keychain helper for access token storage"
```

---

### Task 6: API client with single-flight token refresh

**Files:**
- Create: `NexGenStudy/Networking/APIClient.swift`
- Test: `NexGenStudyTests/APIClientTests.swift`
- Test: `NexGenStudyTests/Support/StubURLProtocol.swift`

**Interfaces:**
- Consumes: `Endpoint`, `NetworkError`, `APIEndpoints.Auth.refresh`.
- Produces:
  - `protocol APIClientProtocol { func send<T: Decodable>(_ endpoint: Endpoint, as type: T.Type) async throws -> T; func send(_ endpoint: Endpoint) async throws }`
  - `final class APIClient: APIClientProtocol` with `static let shared`, `init(session: URLSession = .shared)`, `var accessTokenProvider: (() -> String?)?`, `var accessTokenSink: ((String) -> Void)?`, `var onSessionExpired: (() -> Void)?`
  - `struct RefreshResponse: Decodable { let accessToken: String }`

The refresh token itself is never handled in Swift. The server issues it as an httpOnly cookie scoped to `/api/auth/refresh`; `URLSession`'s shared cookie storage replays it.

- [ ] **Step 1: Write the URLProtocol stub**

Create `NexGenStudyTests/Support/StubURLProtocol.swift`:

```swift
import Foundation

/// Intercepts URLSession traffic in tests. `handler` is set per test case.
final class StubURLProtocol: URLProtocol {
    nonisolated(unsafe) static var handler: ((URLRequest) throws -> (HTTPURLResponse, Data))?
    nonisolated(unsafe) static var requests: [URLRequest] = []

    static func reset() {
        handler = nil
        requests = []
    }

    static func session() -> URLSession {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [StubURLProtocol.self]
        return URLSession(configuration: config)
    }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        StubURLProtocol.requests.append(request)
        guard let handler = StubURLProtocol.handler else {
            client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
            return
        }
        do {
            let (response, data) = try handler(request)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}
```

- [ ] **Step 2: Write the failing test**

Create `NexGenStudyTests/APIClientTests.swift`:

```swift
import XCTest
@testable import NexGenStudy

private struct Echo: Decodable, Equatable { let value: String }

final class APIClientTests: XCTestCase {

    private func makeResponse(_ request: URLRequest, _ status: Int) -> HTTPURLResponse {
        HTTPURLResponse(url: request.url!, statusCode: status,
                        httpVersion: "HTTP/1.1", headerFields: nil)!
    }

    override func setUp() {
        super.setUp()
        StubURLProtocol.reset()
    }

    func testDecodesSuccessfulResponse() async throws {
        StubURLProtocol.handler = { request in
            (self.makeResponse(request, 200), #"{"value":"ok"}"#.data(using: .utf8)!)
        }
        let client = APIClient(session: StubURLProtocol.session())
        let result = try await client.send(Endpoint(path: APIEndpoints.Users.me), as: Echo.self)
        XCTAssertEqual(result, Echo(value: "ok"))
    }

    func testAttachesBearerTokenWhenAvailable() async throws {
        StubURLProtocol.handler = { request in
            (self.makeResponse(request, 200), #"{"value":"ok"}"#.data(using: .utf8)!)
        }
        let client = APIClient(session: StubURLProtocol.session())
        client.accessTokenProvider = { "token-abc" }
        _ = try await client.send(Endpoint(path: APIEndpoints.Users.me), as: Echo.self)
        XCTAssertEqual(StubURLProtocol.requests.first?
            .value(forHTTPHeaderField: "Authorization"), "Bearer token-abc")
    }

    func testRefreshesOnceThenRetriesTheOriginalRequest() async throws {
        var meCallCount = 0
        StubURLProtocol.handler = { request in
            let path = request.url?.path ?? ""
            if path.hasSuffix("/api/auth/refresh") {
                return (self.makeResponse(request, 200),
                        #"{"accessToken":"fresh-token"}"#.data(using: .utf8)!)
            }
            meCallCount += 1
            if meCallCount == 1 {
                return (self.makeResponse(request, 401), Data())
            }
            return (self.makeResponse(request, 200), #"{"value":"ok"}"#.data(using: .utf8)!)
        }

        let client = APIClient(session: StubURLProtocol.session())
        var stored: String?
        client.accessTokenProvider = { stored ?? "stale-token" }
        client.accessTokenSink = { stored = $0 }

        let result = try await client.send(Endpoint(path: APIEndpoints.Users.me), as: Echo.self)
        XCTAssertEqual(result, Echo(value: "ok"))
        XCTAssertEqual(stored, "fresh-token")
        XCTAssertEqual(meCallCount, 2)
    }

    func testFailedRefreshSurfacesUnauthorizedAndSignalsExpiry() async {
        StubURLProtocol.handler = { request in
            (self.makeResponse(request, 401), Data())
        }
        let client = APIClient(session: StubURLProtocol.session())
        var expired = false
        client.onSessionExpired = { expired = true }

        do {
            _ = try await client.send(Endpoint(path: APIEndpoints.Users.me), as: Echo.self)
            XCTFail("expected unauthorized")
        } catch {
            XCTAssertEqual(error as? NetworkError, .unauthorized)
        }
        XCTAssertTrue(expired)
    }

    func testMapsStatusCodesToSpecificErrors() async {
        let cases: [(Int, String, NetworkError)] = [
            (403, #"{"error":"upgrade"}"#, .upgradeRequired("upgrade")),
            (429, #"{"error":"limit"}"#,   .rateLimited("limit")),
            (423, #"{"error":"locked"}"#,  .locked("locked")),
        ]
        for (status, json, expected) in cases {
            StubURLProtocol.handler = { request in
                (self.makeResponse(request, status), json.data(using: .utf8)!)
            }
            let client = APIClient(session: StubURLProtocol.session())
            do {
                _ = try await client.send(Endpoint(path: APIEndpoints.AI.generate), as: Echo.self)
                XCTFail("expected failure for status \(status)")
            } catch {
                XCTAssertEqual(error as? NetworkError, expected)
            }
        }
    }

    func testMapsValidatorErrorsToValidationCase() async {
        StubURLProtocol.handler = { request in
            let json = #"{"errors":[{"msg":"Invalid value","path":"email"}]}"#
            return (self.makeResponse(request, 400), json.data(using: .utf8)!)
        }
        let client = APIClient(session: StubURLProtocol.session())
        do {
            _ = try await client.send(Endpoint(path: APIEndpoints.Auth.register), as: Echo.self)
            XCTFail("expected validation failure")
        } catch {
            XCTAssertEqual(error as? NetworkError, .validation(["Invalid value"]))
        }
    }
}
```

- [ ] **Step 3: Run the test to verify it fails**

```bash
xcodebuild test -project NexGenStudy.xcodeproj -scheme NexGenStudy \
  -destination 'platform=iOS Simulator,name=iPhone 16' 2>&1 | tail -20
```

Expected: FAIL — `cannot find 'APIClient' in scope`.

- [ ] **Step 4: Write the implementation**

```swift
import Foundation

/// Turns `Endpoint`s into decoded models, attaching the bearer token and
/// recovering from an expired access token by refreshing once.
protocol APIClientProtocol {
    func send<T: Decodable>(_ endpoint: Endpoint, as type: T.Type) async throws -> T
    func send(_ endpoint: Endpoint) async throws
}

struct RefreshResponse: Decodable {
    let accessToken: String
}

/// Serialises refresh attempts so N concurrent 401s trigger exactly one refresh.
private actor RefreshCoordinator {
    private var inFlight: Task<String, Error>?

    func refresh(using work: @escaping () async throws -> String) async throws -> String {
        if let inFlight { return try await inFlight.value }
        let task = Task { try await work() }
        inFlight = task
        defer { inFlight = nil }
        return try await task.value
    }
}

final class APIClient: APIClientProtocol {
    static let shared = APIClient()

    /// Reads the current access token. Set by `AuthenticationManager`.
    var accessTokenProvider: (() -> String?)?
    /// Receives a refreshed access token for persistence. Set by `AuthenticationManager`.
    var accessTokenSink: ((String) -> Void)?
    /// Called when refresh fails and the session is unrecoverable.
    var onSessionExpired: (() -> Void)?

    private let session: URLSession
    private let decoder: JSONDecoder
    private let refreshCoordinator = RefreshCoordinator()

    // ponytail: the refresh token lives in URLSession's cookie storage, not the
    // Keychain, because the server only ever issues it as an httpOnly cookie.
    // Upgrade path: return `refreshToken` in the login response body and store
    // it alongside the access token.
    init(session: URLSession = .shared) {
        self.session = session
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        self.decoder = decoder
    }

    func send<T: Decodable>(_ endpoint: Endpoint, as type: T.Type) async throws -> T {
        let data = try await perform(endpoint, allowRefresh: true)
        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            throw NetworkError.decoding
        }
    }

    func send(_ endpoint: Endpoint) async throws {
        _ = try await perform(endpoint, allowRefresh: true)
    }

    // MARK: - Private

    private func perform(_ endpoint: Endpoint, allowRefresh: Bool) async throws -> Data {
        var endpoint = endpoint
        if let token = accessTokenProvider?() {
            endpoint.headers["Authorization"] = "Bearer \(token)"
        }

        let request = try endpoint.urlRequest()
        if AppConfig.networkLoggingEnabled {
            print("→ \(request.httpMethod ?? "") \(request.url?.absoluteString ?? "")")
        }

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw NetworkError.transport(error.localizedDescription)
        }

        guard let http = response as? HTTPURLResponse else {
            throw NetworkError.invalidResponse
        }

        switch http.statusCode {
        case 200...299:
            return data

        case 401 where allowRefresh:
            guard let token = try? await refreshAccessToken() else {
                onSessionExpired?()
                throw NetworkError.unauthorized
            }
            accessTokenSink?(token)
            var retried = endpoint
            retried.headers["Authorization"] = "Bearer \(token)"
            return try await perform(retried, allowRefresh: false)

        case 401:
            onSessionExpired?()
            throw NetworkError.unauthorized

        case 400:
            throw NetworkError.validation(Self.validationMessages(from: data))
        case 403:
            throw NetworkError.upgradeRequired(Self.message(from: data))
        case 423:
            throw NetworkError.locked(Self.message(from: data))
        case 429:
            throw NetworkError.rateLimited(Self.message(from: data))
        default:
            throw NetworkError.server(status: http.statusCode, message: Self.message(from: data))
        }
    }

    private func refreshAccessToken() async throws -> String {
        try await refreshCoordinator.refresh { [session, decoder] in
            let endpoint = Endpoint(path: APIEndpoints.Auth.refresh, method: .post)
            let (data, response) = try await session.data(for: endpoint.urlRequest())
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                throw NetworkError.unauthorized
            }
            return try decoder.decode(RefreshResponse.self, from: data).accessToken
        }
    }

    /// Express error bodies are `{ "error": "..." }`.
    private static func message(from data: Data) -> String? {
        struct Body: Decodable { let error: String? }
        return try? JSONDecoder().decode(Body.self, from: data).error
    }

    /// express-validator bodies are `{ "errors": [{ "msg": "...", ... }] }`.
    /// Falls back to the plain `error` string, which some 400s use instead.
    private static func validationMessages(from data: Data) -> [String] {
        struct Item: Decodable { let msg: String }
        struct Body: Decodable { let errors: [Item]? }
        if let messages = try? JSONDecoder().decode(Body.self, from: data).errors?.map(\.msg),
           !messages.isEmpty {
            return messages
        }
        return [message(from: data)].compactMap { $0 }
    }
}
```

- [ ] **Step 5: Run the tests to verify they pass**

```bash
xcodebuild test -project NexGenStudy.xcodeproj -scheme NexGenStudy \
  -destination 'platform=iOS Simulator,name=iPhone 16' 2>&1 | tail -20
```

Expected: `Executed 18 tests, with 0 failures`.

- [ ] **Step 6: Commit**

```bash
git add NexGenStudy/Networking/APIClient.swift NexGenStudyTests/APIClientTests.swift NexGenStudyTests/Support
git commit -m "feat: add API client with single-flight token refresh"
```

---

### Task 7: Domain entities

**Files:**
- Create: `NexGenStudy/Domain/Entities/Plan.swift`
- Create: `NexGenStudy/Domain/Entities/UserEntity.swift`
- Test: `NexGenStudyTests/UserEntityTests.swift`

**Interfaces:**
- Consumes: nothing.
- Produces:
  - `enum Plan: String, Codable, CaseIterable { case trial = "TRIAL", scholar = "SCHOLAR", researcher = "RESEARCHER" }` with `var displayName: String` and `var rank: Int`
  - `struct UserEntity: Codable, Equatable, Identifiable` with `id`, `email`, `fullName`, `plan`, `mfaEnabled`, `emailVerified: Bool?`, `trialEndsAt: Date?`, `dailyUsageCount: Int?`, `totalGenerations: Int?`, plus `var trialDaysRemaining: Int?`
  - `struct UserResponse: Decodable { let user: UserEntity }` — matches the `{ "user": {...} }` envelope used by `/api/users/me` and `/api/auth/login`

- [ ] **Step 1: Write the failing test**

Create `NexGenStudyTests/UserEntityTests.swift`:

```swift
import XCTest
@testable import NexGenStudy

final class UserEntityTests: XCTestCase {

    private func decoder() -> JSONDecoder {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }

    func testDecodesTheLoginResponseShape() throws {
        let json = """
        {"user":{"id":"u1","email":"a@b.com","fullName":"Alex Morgan",
        "plan":"SCHOLAR","mfaEnabled":false}}
        """.data(using: .utf8)!
        let response = try decoder().decode(UserResponse.self, from: json)
        XCTAssertEqual(response.user.id, "u1")
        XCTAssertEqual(response.user.fullName, "Alex Morgan")
        XCTAssertEqual(response.user.plan, .scholar)
        XCTAssertFalse(response.user.mfaEnabled)
    }

    func testDecodesTheFullMeResponseShape() throws {
        let json = """
        {"user":{"id":"u1","email":"a@b.com","fullName":"Alex","plan":"TRIAL",
        "mfaEnabled":true,"emailVerified":false,"trialEndsAt":"2026-08-01T00:00:00.000Z",
        "dailyUsageCount":2,"totalGenerations":11}}
        """.data(using: .utf8)!
        let user = try decoder().decode(UserResponse.self, from: json).user
        XCTAssertEqual(user.plan, .trial)
        XCTAssertEqual(user.dailyUsageCount, 2)
        XCTAssertEqual(user.totalGenerations, 11)
        XCTAssertNotNil(user.trialEndsAt)
    }

    func testTrialDaysRemainingRoundsUpAndFloorsAtZero() {
        let future = Date().addingTimeInterval(3 * 24 * 3600 + 60)
        let past   = Date().addingTimeInterval(-3600)
        XCTAssertEqual(UserEntity.fixture(trialEndsAt: future).trialDaysRemaining, 4)
        XCTAssertEqual(UserEntity.fixture(trialEndsAt: past).trialDaysRemaining, 0)
        XCTAssertNil(UserEntity.fixture(trialEndsAt: nil).trialDaysRemaining)
    }

    func testPlanRankOrdersTrialBelowScholarBelowResearcher() {
        XCTAssertLessThan(Plan.trial.rank, Plan.scholar.rank)
        XCTAssertLessThan(Plan.scholar.rank, Plan.researcher.rank)
    }
}

private extension UserEntity {
    static func fixture(trialEndsAt: Date?) -> UserEntity {
        UserEntity(id: "u1", email: "a@b.com", fullName: "Alex", plan: .trial,
                   mfaEnabled: false, emailVerified: nil, trialEndsAt: trialEndsAt,
                   dailyUsageCount: nil, totalGenerations: nil)
    }
}
```

- [ ] **Step 2: Run the test to verify it fails**

```bash
xcodebuild test -project NexGenStudy.xcodeproj -scheme NexGenStudy \
  -destination 'platform=iOS Simulator,name=iPhone 16' 2>&1 | tail -20
```

Expected: FAIL — `cannot find 'UserResponse' in scope`.

- [ ] **Step 3: Write `Plan.swift`**

```swift
import Foundation

/// Subscription tier, matching the Prisma `Plan` enum.
enum Plan: String, Codable, CaseIterable {
    case trial      = "TRIAL"
    case scholar    = "SCHOLAR"
    case researcher = "RESEARCHER"

    var displayName: String {
        switch self {
        case .trial:      return "Trial"
        case .scholar:    return "Scholar"
        case .researcher: return "Researcher"
        }
    }

    /// Ordering used for "does this plan meet the requirement" checks.
    var rank: Int {
        switch self {
        case .trial:      return 0
        case .scholar:    return 1
        case .researcher: return 2
        }
    }
}
```

- [ ] **Step 4: Write `UserEntity.swift`**

```swift
import Foundation

/// The signed-in user. Optional fields are present on `/api/users/me` but not
/// on the smaller `/api/auth/login` payload.
struct UserEntity: Codable, Equatable, Identifiable {
    let id: String
    let email: String
    let fullName: String
    let plan: Plan
    let mfaEnabled: Bool
    let emailVerified: Bool?
    let trialEndsAt: Date?
    let dailyUsageCount: Int?
    let totalGenerations: Int?

    /// Whole days left on the trial, rounded up. `nil` when no trial end is known.
    var trialDaysRemaining: Int? {
        guard let trialEndsAt else { return nil }
        let seconds = trialEndsAt.timeIntervalSinceNow
        guard seconds > 0 else { return 0 }
        return Int(ceil(seconds / 86_400))
    }
}

/// Both `/api/auth/login` and `/api/users/me` wrap the user in a `user` key.
struct UserResponse: Decodable {
    let user: UserEntity
}
```

- [ ] **Step 5: Run the tests to verify they pass**

```bash
xcodebuild test -project NexGenStudy.xcodeproj -scheme NexGenStudy \
  -destination 'platform=iOS Simulator,name=iPhone 16' 2>&1 | tail -20
```

Expected: `Executed 22 tests, with 0 failures`.

- [ ] **Step 6: Commit**

```bash
git add NexGenStudy/Domain NexGenStudyTests/UserEntityTests.swift
git commit -m "feat: add Plan and UserEntity domain models"
```

---

### Task 8: Auth models and API service

**Files:**
- Create: `NexGenStudy/Features/Authentication/Models/AuthModels.swift`
- Create: `NexGenStudy/Networking/AuthAPIService.swift`
- Test: `NexGenStudyTests/AuthAPIServiceTests.swift`

**Interfaces:**
- Consumes: `APIClientProtocol`, `Endpoint`, `APIEndpoints.Auth`, `UserEntity`, `UserResponse`.
- Produces:
  - `enum LoginOutcome: Equatable { case session(user: UserEntity, accessToken: String); case mfaRequired }`
  - `struct RegisterResponse: Decodable { let userId: String }`
  - `struct MFASetupResponse: Decodable { let secret: String; let otpauthUrl: String }`
  - `struct MFAVerifyResponse: Decodable { let backupCodes: [String] }`
  - `protocol AuthAPIServicing` with `register(email:password:fullName:) async throws -> String`, `login(email:password:mfaCode:) async throws -> LoginOutcome`, `logout() async throws`, `forgotPassword(email:) async throws`, `resetPassword(token:password:) async throws`, `mfaSetup() async throws -> MFASetupResponse`, `mfaVerify(code:) async throws -> [String]`, `mfaDisable(code:) async throws`
  - `final class AuthAPIService: AuthAPIServicing` with `init(client: APIClientProtocol = APIClient.shared)`

The login endpoint is the one that needs care: on success it returns `{ user, accessToken }`, but when MFA is enabled it returns HTTP 200 with `{ requiresMfa: true }` and no token. `LoginOutcome` models both.

- [ ] **Step 1: Write the failing test**

Create `NexGenStudyTests/AuthAPIServiceTests.swift`:

```swift
import XCTest
@testable import NexGenStudy

/// Records the endpoints it is asked for and replays canned JSON.
private final class MockAPIClient: APIClientProtocol {
    var responses: [String: String] = [:]
    var error: Error?
    private(set) var sentEndpoints: [Endpoint] = []

    func send<T: Decodable>(_ endpoint: Endpoint, as type: T.Type) async throws -> T {
        sentEndpoints.append(endpoint)
        if let error { throw error }
        guard let json = responses[endpoint.path],
              let data = json.data(using: .utf8) else {
            throw NetworkError.decoding
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(T.self, from: data)
    }

    func send(_ endpoint: Endpoint) async throws {
        sentEndpoints.append(endpoint)
        if let error { throw error }
    }
}

final class AuthAPIServiceTests: XCTestCase {

    func testLoginReturnsSessionWhenTokenPresent() async throws {
        let client = MockAPIClient()
        client.responses[APIEndpoints.Auth.login] = """
        {"user":{"id":"u1","email":"a@b.com","fullName":"Alex","plan":"TRIAL",
        "mfaEnabled":false},"accessToken":"tok"}
        """
        let service = AuthAPIService(client: client)
        let outcome = try await service.login(email: "a@b.com", password: "Passw0rd", mfaCode: nil)
        XCTAssertEqual(outcome, .session(
            user: UserEntity(id: "u1", email: "a@b.com", fullName: "Alex", plan: .trial,
                             mfaEnabled: false, emailVerified: nil, trialEndsAt: nil,
                             dailyUsageCount: nil, totalGenerations: nil),
            accessToken: "tok"))
    }

    func testLoginReturnsMFARequiredWhenServerAsksForACode() async throws {
        let client = MockAPIClient()
        client.responses[APIEndpoints.Auth.login] = #"{"requiresMfa":true}"#
        let service = AuthAPIService(client: client)
        let outcome = try await service.login(email: "a@b.com", password: "Passw0rd", mfaCode: nil)
        XCTAssertEqual(outcome, .mfaRequired)
    }

    func testLoginSendsMFACodeWhenProvided() async throws {
        let client = MockAPIClient()
        client.responses[APIEndpoints.Auth.login] = """
        {"user":{"id":"u1","email":"a@b.com","fullName":"Alex","plan":"TRIAL",
        "mfaEnabled":true},"accessToken":"tok"}
        """
        let service = AuthAPIService(client: client)
        _ = try await service.login(email: "a@b.com", password: "Passw0rd", mfaCode: "123456")

        let body = try XCTUnwrap(client.sentEndpoints.first?.body)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: Any])
        XCTAssertEqual(json["mfaCode"] as? String, "123456")
    }

    func testLoginOmitsMFACodeKeyWhenNil() async throws {
        let client = MockAPIClient()
        client.responses[APIEndpoints.Auth.login] = #"{"requiresMfa":true}"#
        let service = AuthAPIService(client: client)
        _ = try await service.login(email: "a@b.com", password: "Passw0rd", mfaCode: nil)

        let body = try XCTUnwrap(client.sentEndpoints.first?.body)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: Any])
        XCTAssertNil(json["mfaCode"])
    }

    func testRegisterPostsTermsAcceptedAndReturnsUserId() async throws {
        let client = MockAPIClient()
        client.responses[APIEndpoints.Auth.register] = #"{"userId":"u9"}"#
        let service = AuthAPIService(client: client)
        let id = try await service.register(email: "a@b.com", password: "Passw0rd", fullName: "Alex")
        XCTAssertEqual(id, "u9")

        let body = try XCTUnwrap(client.sentEndpoints.first?.body)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: Any])
        XCTAssertEqual(json["termsAccepted"] as? String, "true")
    }

    func testMFAVerifyReturnsBackupCodes() async throws {
        let client = MockAPIClient()
        client.responses[APIEndpoints.Auth.mfaVerify] = #"{"backupCodes":["aaa","bbb"]}"#
        let service = AuthAPIService(client: client)
        let codes = try await service.mfaVerify(code: "123456")
        XCTAssertEqual(codes, ["aaa", "bbb"])
    }
}
```

- [ ] **Step 2: Run the test to verify it fails**

```bash
xcodebuild test -project NexGenStudy.xcodeproj -scheme NexGenStudy \
  -destination 'platform=iOS Simulator,name=iPhone 16' 2>&1 | tail -20
```

Expected: FAIL — `cannot find 'AuthAPIService' in scope`.

- [ ] **Step 3: Write `AuthModels.swift`**

`termsAccepted` is a string because the server validator is `body('termsAccepted').equals('true')`, which compares against the string `"true"`.

```swift
import Foundation

// MARK: - Requests

struct RegisterRequest: Encodable {
    let email: String
    let password: String
    let fullName: String
    /// The server validator is `.equals('true')` — a string, not a boolean.
    let termsAccepted = "true"
}

struct LoginRequest: Encodable {
    let email: String
    let password: String
    /// Omitted entirely when nil, so the first attempt can discover MFA.
    let mfaCode: String?
}

struct ForgotPasswordRequest: Encodable {
    let email: String
}

struct ResetPasswordRequest: Encodable {
    let token: String
    let password: String
}

struct MFACodeRequest: Encodable {
    let code: String
}

// MARK: - Responses

struct RegisterResponse: Decodable {
    let userId: String
}

/// `/api/auth/login` answers in one of two shapes; both fields are optional so
/// one type decodes either.
struct LoginResponse: Decodable {
    let user: UserEntity?
    let accessToken: String?
    let requiresMfa: Bool?
}

struct MFASetupResponse: Decodable {
    let secret: String
    let otpauthUrl: String

    private enum CodingKeys: String, CodingKey {
        case secret
        case otpauthUrl = "otpauth_url"
    }
}

struct MFAVerifyResponse: Decodable {
    let backupCodes: [String]
}

/// What a completed login attempt produced.
enum LoginOutcome: Equatable {
    case session(user: UserEntity, accessToken: String)
    case mfaRequired
}
```

- [ ] **Step 4: Write `AuthAPIService.swift`**

```swift
import Foundation

/// Every call against the `/api/auth` router.
protocol AuthAPIServicing {
    func register(email: String, password: String, fullName: String) async throws -> String
    func login(email: String, password: String, mfaCode: String?) async throws -> LoginOutcome
    func logout() async throws
    func forgotPassword(email: String) async throws
    func resetPassword(token: String, password: String) async throws
    func mfaSetup() async throws -> MFASetupResponse
    func mfaVerify(code: String) async throws -> [String]
    func mfaDisable(code: String) async throws
}

final class AuthAPIService: AuthAPIServicing {
    private let client: APIClientProtocol

    init(client: APIClientProtocol = APIClient.shared) {
        self.client = client
    }

    func register(email: String, password: String, fullName: String) async throws -> String {
        let endpoint = try Endpoint.json(
            APIEndpoints.Auth.register, .post,
            body: RegisterRequest(email: email, password: password, fullName: fullName)
        )
        return try await client.send(endpoint, as: RegisterResponse.self).userId
    }

    func login(email: String, password: String, mfaCode: String?) async throws -> LoginOutcome {
        let endpoint = try Endpoint.json(
            APIEndpoints.Auth.login, .post,
            body: LoginRequest(email: email, password: password, mfaCode: mfaCode)
        )
        let response = try await client.send(endpoint, as: LoginResponse.self)
        if let user = response.user, let token = response.accessToken {
            return .session(user: user, accessToken: token)
        }
        return .mfaRequired
    }

    func logout() async throws {
        try await client.send(Endpoint(path: APIEndpoints.Auth.logout, method: .post))
    }

    func forgotPassword(email: String) async throws {
        let endpoint = try Endpoint.json(
            APIEndpoints.Auth.forgotPassword, .post,
            body: ForgotPasswordRequest(email: email)
        )
        try await client.send(endpoint)
    }

    func resetPassword(token: String, password: String) async throws {
        let endpoint = try Endpoint.json(
            APIEndpoints.Auth.resetPassword, .post,
            body: ResetPasswordRequest(token: token, password: password)
        )
        try await client.send(endpoint)
    }

    func mfaSetup() async throws -> MFASetupResponse {
        let endpoint = Endpoint(path: APIEndpoints.Auth.mfaSetup, method: .post)
        return try await client.send(endpoint, as: MFASetupResponse.self)
    }

    func mfaVerify(code: String) async throws -> [String] {
        let endpoint = try Endpoint.json(
            APIEndpoints.Auth.mfaVerify, .post, body: MFACodeRequest(code: code)
        )
        return try await client.send(endpoint, as: MFAVerifyResponse.self).backupCodes
    }

    func mfaDisable(code: String) async throws {
        let endpoint = try Endpoint.json(
            APIEndpoints.Auth.mfaDisable, .post, body: MFACodeRequest(code: code)
        )
        try await client.send(endpoint)
    }
}
```

- [ ] **Step 5: Run the tests to verify they pass**

```bash
xcodebuild test -project NexGenStudy.xcodeproj -scheme NexGenStudy \
  -destination 'platform=iOS Simulator,name=iPhone 16' 2>&1 | tail -20
```

Expected: `Executed 28 tests, with 0 failures`.

- [ ] **Step 6: Commit**

```bash
git add NexGenStudy/Features/Authentication NexGenStudy/Networking/AuthAPIService.swift NexGenStudyTests/AuthAPIServiceTests.swift
git commit -m "feat: add auth models and API service"
```

---

### Task 9: Authentication manager

**Files:**
- Create: `NexGenStudy/Services/AuthenticationManager.swift`
- Create: `NexGenStudy/Core/Helpers/PasswordPolicy.swift`
- Test: `NexGenStudyTests/AuthenticationManagerTests.swift`
- Test: `NexGenStudyTests/PasswordPolicyTests.swift`

**Interfaces:**
- Consumes: `AuthAPIServicing`, `KeychainHelper`, `APIClient.shared`, `UserEntity`, `LoginOutcome`.
- Produces:
  - `enum PasswordPolicy { static func validate(_ password: String) -> String? }` — returns nil when valid, else a message
  - `@MainActor final class AuthenticationManager: ObservableObject` with
    `enum SessionState: Equatable { case unauthenticated, authenticating, mfaChallenge, authenticated(UserEntity) }`,
    `@Published private(set) var state: SessionState`,
    `var isAuthenticated: Bool`, `var currentUser: UserEntity?`,
    `func restoreSession()`, `func signIn(email:password:) async throws`,
    `func submitMFACode(_ code: String) async throws`, `func cancelMFAChallenge()`,
    `func signUp(email:password:fullName:) async throws`, `func signOut() async`,
    `func refreshCurrentUser() async`
  - `init(service: AuthAPIServicing, keychain: KeychainHelper, client: APIClient)`

`restoreSession()` optimistically enters `.authenticated` from a stored token only after `/api/users/me` confirms it, so a revoked token never yields a half-signed-in UI.

- [ ] **Step 1: Write the failing password policy test**

Create `NexGenStudyTests/PasswordPolicyTests.swift`:

```swift
import XCTest
@testable import NexGenStudy

final class PasswordPolicyTests: XCTestCase {
    func testAcceptsAPasswordMeetingEveryServerRule() {
        XCTAssertNil(PasswordPolicy.validate("Passw0rd"))
    }

    func testRejectsShortPasswords() {
        XCTAssertNotNil(PasswordPolicy.validate("Pas1a"))
    }

    func testRejectsMissingUppercase() {
        XCTAssertNotNil(PasswordPolicy.validate("passw0rdd"))
    }

    func testRejectsMissingLowercase() {
        XCTAssertNotNil(PasswordPolicy.validate("PASSW0RDD"))
    }

    func testRejectsMissingDigit() {
        XCTAssertNotNil(PasswordPolicy.validate("Passworddd"))
    }
}
```

- [ ] **Step 2: Write the failing authentication manager test**

Create `NexGenStudyTests/AuthenticationManagerTests.swift`:

```swift
import XCTest
@testable import NexGenStudy

private final class MockAuthService: AuthAPIServicing {
    var loginOutcomes: [LoginOutcome] = []
    var loginError: Error?
    private(set) var loginCalls: [(email: String, password: String, mfaCode: String?)] = []
    var registeredUserId = "u9"

    func register(email: String, password: String, fullName: String) async throws -> String {
        registeredUserId
    }

    func login(email: String, password: String, mfaCode: String?) async throws -> LoginOutcome {
        loginCalls.append((email, password, mfaCode))
        if let loginError { throw loginError }
        return loginOutcomes.isEmpty ? .mfaRequired : loginOutcomes.removeFirst()
    }

    func logout() async throws {}
    func forgotPassword(email: String) async throws {}
    func resetPassword(token: String, password: String) async throws {}
    func mfaSetup() async throws -> MFASetupResponse {
        MFASetupResponse(secret: "S", otpauthUrl: "otpauth://x")
    }
    func mfaVerify(code: String) async throws -> [String] { ["a"] }
    func mfaDisable(code: String) async throws {}
}

private func makeUser(plan: Plan = .trial, mfa: Bool = false) -> UserEntity {
    UserEntity(id: "u1", email: "a@b.com", fullName: "Alex", plan: plan,
               mfaEnabled: mfa, emailVerified: nil, trialEndsAt: nil,
               dailyUsageCount: nil, totalGenerations: nil)
}

@MainActor
final class AuthenticationManagerTests: XCTestCase {

    private var keychain: KeychainHelper!

    override func setUp() {
        super.setUp()
        keychain = KeychainHelper(service: "com.W9464NC4J7.nexgenstudy.tests.auth")
        keychain.delete(AppConstants.Keychain.accessToken)
    }

    override func tearDown() {
        keychain.delete(AppConstants.Keychain.accessToken)
        super.tearDown()
    }

    private func makeManager(_ service: MockAuthService) -> AuthenticationManager {
        AuthenticationManager(service: service, keychain: keychain, client: APIClient())
    }

    func testSuccessfulSignInStoresTokenAndAuthenticates() async throws {
        let service = MockAuthService()
        service.loginOutcomes = [.session(user: makeUser(), accessToken: "tok")]
        let manager = makeManager(service)

        try await manager.signIn(email: "a@b.com", password: "Passw0rd")

        XCTAssertEqual(manager.state, .authenticated(makeUser()))
        XCTAssertEqual(keychain.read(AppConstants.Keychain.accessToken), "tok")
    }

    func testMFAChallengeIsEnteredWithoutStoringAToken() async throws {
        let service = MockAuthService()
        service.loginOutcomes = [.mfaRequired]
        let manager = makeManager(service)

        try await manager.signIn(email: "a@b.com", password: "Passw0rd")

        XCTAssertEqual(manager.state, .mfaChallenge)
        XCTAssertNil(keychain.read(AppConstants.Keychain.accessToken))
    }

    func testSubmittingTheMFACodeReplaysTheOriginalCredentials() async throws {
        let service = MockAuthService()
        service.loginOutcomes = [.mfaRequired,
                                 .session(user: makeUser(mfa: true), accessToken: "tok")]
        let manager = makeManager(service)

        try await manager.signIn(email: "a@b.com", password: "Passw0rd")
        try await manager.submitMFACode("123456")

        XCTAssertEqual(service.loginCalls.count, 2)
        XCTAssertNil(service.loginCalls[0].mfaCode)
        XCTAssertEqual(service.loginCalls[1].mfaCode, "123456")
        XCTAssertEqual(service.loginCalls[1].password, "Passw0rd")
        XCTAssertEqual(manager.state, .authenticated(makeUser(mfa: true)))
    }

    func testCancellingTheChallengeClearsHeldCredentials() async throws {
        let service = MockAuthService()
        service.loginOutcomes = [.mfaRequired]
        let manager = makeManager(service)

        try await manager.signIn(email: "a@b.com", password: "Passw0rd")
        manager.cancelMFAChallenge()

        XCTAssertEqual(manager.state, .unauthenticated)

        do {
            try await manager.submitMFACode("123456")
            XCTFail("expected the challenge to be gone")
        } catch {
            XCTAssertEqual(error as? NetworkError, .unauthorized)
        }
    }

    func testFailedSignInReturnsToUnauthenticated() async {
        let service = MockAuthService()
        service.loginError = NetworkError.server(status: 401, message: "Invalid email or password.")
        let manager = makeManager(service)

        do {
            try await manager.signIn(email: "a@b.com", password: "wrong")
            XCTFail("expected failure")
        } catch {
            XCTAssertEqual(manager.state, .unauthenticated)
        }
    }

    func testSignUpThenSignsInAutomatically() async throws {
        let service = MockAuthService()
        service.loginOutcomes = [.session(user: makeUser(), accessToken: "tok")]
        let manager = makeManager(service)

        try await manager.signUp(email: "a@b.com", password: "Passw0rd", fullName: "Alex")

        XCTAssertEqual(manager.state, .authenticated(makeUser()))
        XCTAssertEqual(service.loginCalls.count, 1)
    }

    func testSignOutClearsTheStoredToken() async throws {
        let service = MockAuthService()
        service.loginOutcomes = [.session(user: makeUser(), accessToken: "tok")]
        let manager = makeManager(service)
        try await manager.signIn(email: "a@b.com", password: "Passw0rd")

        await manager.signOut()

        XCTAssertEqual(manager.state, .unauthenticated)
        XCTAssertNil(keychain.read(AppConstants.Keychain.accessToken))
    }
}
```

- [ ] **Step 3: Run the tests to verify they fail**

```bash
xcodebuild test -project NexGenStudy.xcodeproj -scheme NexGenStudy \
  -destination 'platform=iOS Simulator,name=iPhone 16' 2>&1 | tail -20
```

Expected: FAIL — `cannot find 'AuthenticationManager' in scope` and `cannot find 'PasswordPolicy' in scope`.

- [ ] **Step 4: Write `PasswordPolicy.swift`**

```swift
import Foundation

/// Mirrors the server validator: min 8 characters with a lowercase letter, an
/// uppercase letter and a digit. Checked client-side so the user sees the rule
/// before a round trip, not as a 400.
enum PasswordPolicy {
    /// Returns nil when the password is acceptable, otherwise the reason.
    static func validate(_ password: String) -> String? {
        guard password.count >= AppConfig.minPasswordLength else {
            return "Password must be at least \(AppConfig.minPasswordLength) characters."
        }
        guard password.rangeOfCharacter(from: .lowercaseLetters) != nil else {
            return "Password must include a lowercase letter."
        }
        guard password.rangeOfCharacter(from: .uppercaseLetters) != nil else {
            return "Password must include an uppercase letter."
        }
        guard password.rangeOfCharacter(from: .decimalDigits) != nil else {
            return "Password must include a number."
        }
        return nil
    }
}
```

- [ ] **Step 5: Write `AuthenticationManager.swift`**

```swift
import Foundation
import Combine

/// Owns the signed-in session: persists the access token, exposes the current
/// user, and drives the app's logged-in / logged-out routing.
@MainActor
final class AuthenticationManager: ObservableObject {

    enum SessionState: Equatable {
        case unauthenticated
        case authenticating
        case mfaChallenge
        case authenticated(UserEntity)
    }

    @Published private(set) var state: SessionState = .unauthenticated

    private let service: AuthAPIServicing
    private let keychain: KeychainHelper
    private let client: APIClient

    /// Credentials held only for the duration of an MFA challenge. Never
    /// persisted — the server requires the full login payload plus the code.
    private var pendingCredentials: (email: String, password: String)?

    init(service: AuthAPIServicing = AuthAPIService(),
         keychain: KeychainHelper = .standard,
         client: APIClient = .shared) {
        self.service = service
        self.keychain = keychain
        self.client = client

        client.accessTokenProvider = { [weak keychain] in
            keychain?.read(AppConstants.Keychain.accessToken)
        }
        client.accessTokenSink = { [weak keychain] token in
            keychain?.save(token, for: AppConstants.Keychain.accessToken)
        }
        client.onSessionExpired = { [weak self] in
            Task { @MainActor in self?.clearSession() }
        }
    }

    var isAuthenticated: Bool {
        if case .authenticated = state { return true }
        return false
    }

    var currentUser: UserEntity? {
        if case let .authenticated(user) = state { return user }
        return nil
    }

    // MARK: - Session lifecycle

    /// Confirms a stored token against the server before showing signed-in UI.
    func restoreSession() {
        guard keychain.read(AppConstants.Keychain.accessToken) != nil else { return }
        Task { await refreshCurrentUser() }
    }

    func refreshCurrentUser() async {
        do {
            let response = try await client.send(
                Endpoint(path: APIEndpoints.Users.me), as: UserResponse.self
            )
            state = .authenticated(response.user)
        } catch {
            clearSession()
        }
    }

    // MARK: - Actions

    func signIn(email: String, password: String) async throws {
        state = .authenticating
        do {
            let outcome = try await service.login(email: email, password: password, mfaCode: nil)
            switch outcome {
            case let .session(user, token):
                store(token: token, user: user)
            case .mfaRequired:
                pendingCredentials = (email, password)
                state = .mfaChallenge
            }
        } catch {
            state = .unauthenticated
            throw error
        }
    }

    func submitMFACode(_ code: String) async throws {
        guard let credentials = pendingCredentials else {
            throw NetworkError.unauthorized
        }
        do {
            let outcome = try await service.login(email: credentials.email,
                                                  password: credentials.password,
                                                  mfaCode: code)
            guard case let .session(user, token) = outcome else {
                throw NetworkError.unauthorized
            }
            pendingCredentials = nil
            store(token: token, user: user)
        } catch {
            // Stay in the challenge so the user can retype the code.
            throw error
        }
    }

    func cancelMFAChallenge() {
        pendingCredentials = nil
        state = .unauthenticated
    }

    /// Registration returns no session, so sign in straight after it succeeds.
    func signUp(email: String, password: String, fullName: String) async throws {
        state = .authenticating
        do {
            _ = try await service.register(email: email, password: password, fullName: fullName)
        } catch {
            state = .unauthenticated
            throw error
        }
        try await signIn(email: email, password: password)
    }

    func signOut() async {
        try? await service.logout()
        clearSession()
    }

    // MARK: - Private

    private func store(token: String, user: UserEntity) {
        keychain.save(token, for: AppConstants.Keychain.accessToken)
        state = .authenticated(user)
    }

    private func clearSession() {
        keychain.delete(AppConstants.Keychain.accessToken)
        pendingCredentials = nil
        state = .unauthenticated
    }
}
```

- [ ] **Step 6: Run the tests to verify they pass**

```bash
xcodebuild test -project NexGenStudy.xcodeproj -scheme NexGenStudy \
  -destination 'platform=iOS Simulator,name=iPhone 16' 2>&1 | tail -20
```

Expected: `Executed 40 tests, with 0 failures`.

- [ ] **Step 7: Commit**

```bash
git add NexGenStudy/Services NexGenStudy/Core/Helpers/PasswordPolicy.swift NexGenStudyTests/AuthenticationManagerTests.swift NexGenStudyTests/PasswordPolicyTests.swift
git commit -m "feat: add authentication manager with MFA challenge handling"
```

---

### Task 10: Dependency container

**Files:**
- Create: `NexGenStudy/Core/DI/DIContainer.swift`
- Test: `NexGenStudyTests/DIContainerTests.swift`

**Interfaces:**
- Consumes: `AuthenticationManager`, `AuthAPIService`.
- Produces: `@MainActor final class DIContainer { static let shared: DIContainer; let authManager: AuthenticationManager }`

- [ ] **Step 1: Write the failing test**

Create `NexGenStudyTests/DIContainerTests.swift`:

```swift
import XCTest
@testable import NexGenStudy

@MainActor
final class DIContainerTests: XCTestCase {
    func testSharedContainerVendsTheSameAuthManager() {
        let first = DIContainer.shared.authManager
        let second = DIContainer.shared.authManager
        XCTAssertTrue(first === second)
    }

    func testAuthManagerStartsUnauthenticated() {
        DIContainer.shared.authManager.signOutForTesting()
        XCTAssertEqual(DIContainer.shared.authManager.state, .unauthenticated)
    }
}
```

- [ ] **Step 2: Add the test hook to `AuthenticationManager`**

Append inside `AuthenticationManager` (below `clearSession`):

```swift
    #if DEBUG
    /// Test hook — clears state without a network round trip.
    func signOutForTesting() {
        clearSession()
    }
    #endif
```

- [ ] **Step 3: Run the test to verify it fails**

```bash
xcodebuild test -project NexGenStudy.xcodeproj -scheme NexGenStudy \
  -destination 'platform=iOS Simulator,name=iPhone 16' 2>&1 | tail -20
```

Expected: FAIL — `cannot find 'DIContainer' in scope`.

- [ ] **Step 4: Write the implementation**

```swift
import Foundation

/// Single composition root. Long-lived services are built once here and handed
/// to views through the SwiftUI environment.
@MainActor
final class DIContainer {
    static let shared = DIContainer()

    let authManager: AuthenticationManager

    private init() {
        authManager = AuthenticationManager()
    }
}
```

- [ ] **Step 5: Run the tests to verify they pass**

```bash
xcodebuild test -project NexGenStudy.xcodeproj -scheme NexGenStudy \
  -destination 'platform=iOS Simulator,name=iPhone 16' 2>&1 | tail -20
```

Expected: `Executed 42 tests, with 0 failures`.

- [ ] **Step 6: Commit**

```bash
git add NexGenStudy/Core/DI NexGenStudy/Services/AuthenticationManager.swift NexGenStudyTests/DIContainerTests.swift
git commit -m "feat: add dependency container"
```

---

### Task 11: Shared UI components

**Files:**
- Create: `NexGenStudy/Custom Components/PrimaryButton.swift`
- Create: `NexGenStudy/Custom Components/CustomTextField.swift`
- Create: `NexGenStudy/Custom Components/CustomSecureField.swift`
- Create: `NexGenStudy/Custom Components/NexGenLogoMark.swift`
- Create: `NexGenStudy/Custom Components/InlineErrorBanner.swift`

**Interfaces:**
- Consumes: `AppColor`, `AppFont`, `Spacing`, `Radius`.
- Produces:
  - `PrimaryButton(title: String, isLoading: Bool = false, isEnabled: Bool = true, action: () -> Void)`
  - `CustomTextField(title: String, placeholder: String, text: Binding<String>, keyboard: UIKeyboardType = .default, contentType: UITextContentType? = nil, hint: String? = nil)`
  - `CustomSecureField(title: String, placeholder: String, text: Binding<String>, hint: String? = nil)`
  - `NexGenLogoMark(size: CGFloat = 44)`
  - `InlineErrorBanner(message: String?)` — renders nothing when the message is nil

There is no unit test here: these are pure presentation with no branching logic beyond `isLoading`. Their behaviour is covered where they are used.

- [ ] **Step 1: Port the four components from the reference project**

```bash
cd /Users/rishinandan/Documents/NexGen/NexGenStudy-IOS
mkdir -p "NexGenStudy/Custom Components"
cp "../NexGen-IOS/NexGenChat/Custom Components/PrimaryButton.swift"     "NexGenStudy/Custom Components/"
cp "../NexGen-IOS/NexGenChat/Custom Components/CustomTextField.swift"   "NexGenStudy/Custom Components/"
cp "../NexGen-IOS/NexGenChat/Custom Components/CustomSecureField.swift" "NexGenStudy/Custom Components/"
cp "../NexGen-IOS/NexGenChat/Custom Components/NexGenLogoMark.swift"    "NexGenStudy/Custom Components/"
```

- [ ] **Step 2: Reconcile the ported components with the interfaces above**

Open each copied file. If its initialiser does not match the signature listed under **Interfaces**, adjust it to match — later tasks call these exact signatures. In particular `CustomTextField` and `CustomSecureField` must accept a `hint: String?` and render it under the field in `AppFont.caption()` / `AppColor.muted`; add that parameter if the port lacks it.

- [ ] **Step 3: Write `InlineErrorBanner.swift`**

```swift
import SwiftUI

/// Inline form error. Renders nothing when there is no message.
struct InlineErrorBanner: View {
    let message: String?

    var body: some View {
        if let message {
            Text(message)
                .font(AppFont.caption())
                .foregroundStyle(AppColor.danger)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(Spacing.md)
                .background(AppColor.danger.opacity(0.08))
                .overlay(
                    RoundedRectangle(cornerRadius: Radius.sm)
                        .stroke(AppColor.danger.opacity(0.25), lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: Radius.sm))
                .accessibilityAddTraits(.isStaticText)
        }
    }
}

#Preview {
    VStack(spacing: Spacing.lg) {
        InlineErrorBanner(message: "Invalid email or password.")
        InlineErrorBanner(message: nil)
    }
    .padding()
    .background(AppColor.background)
}
```

- [ ] **Step 4: Verify the project still builds**

```bash
xcodebuild test -project NexGenStudy.xcodeproj -scheme NexGenStudy \
  -destination 'platform=iOS Simulator,name=iPhone 16' 2>&1 | tail -20
```

Expected: `Executed 42 tests, with 0 failures`.

- [ ] **Step 5: Commit**

```bash
git add "NexGenStudy/Custom Components"
git commit -m "feat: add shared form and branding components"
```

---

### Task 12: Sign-in screen

**Files:**
- Create: `NexGenStudy/Features/Authentication/ViewModels/LoginViewModel.swift`
- Create: `NexGenStudy/Features/Authentication/Views/SignInView.swift`
- Test: `NexGenStudyTests/LoginViewModelTests.swift`

**Interfaces:**
- Consumes: `AuthenticationManager`, `InlineErrorBanner`, `CustomTextField`, `CustomSecureField`, `PrimaryButton`.
- Produces: `@MainActor final class LoginViewModel: ObservableObject` with `@Published var email`, `@Published var password`, `@Published private(set) var errorMessage: String?`, `@Published private(set) var isSubmitting: Bool`, `var canSubmit: Bool`, `func submit(using manager: AuthenticationManager) async`; and `SignInView(onForgotPassword: () -> Void)`.

- [ ] **Step 1: Write the failing test**

Create `NexGenStudyTests/LoginViewModelTests.swift`:

```swift
import XCTest
@testable import NexGenStudy

@MainActor
final class LoginViewModelTests: XCTestCase {

    func testCannotSubmitWithoutBothFields() {
        let viewModel = LoginViewModel()
        XCTAssertFalse(viewModel.canSubmit)

        viewModel.email = "a@b.com"
        XCTAssertFalse(viewModel.canSubmit)

        viewModel.password = "Passw0rd"
        XCTAssertTrue(viewModel.canSubmit)
    }

    func testWhitespaceOnlyInputDoesNotCount() {
        let viewModel = LoginViewModel()
        viewModel.email = "   "
        viewModel.password = "   "
        XCTAssertFalse(viewModel.canSubmit)
    }

    func testRejectsAnObviouslyInvalidEmailBeforeSubmitting() async {
        let viewModel = LoginViewModel()
        viewModel.email = "not-an-email"
        viewModel.password = "Passw0rd"

        await viewModel.submit(using: AuthenticationManager(
            service: AlwaysFailingAuthService(), keychain: .standard, client: APIClient()))

        XCTAssertEqual(viewModel.errorMessage, "Enter a valid email address.")
        XCTAssertFalse(viewModel.isSubmitting)
    }

    func testSurfacesTheServerMessageOnFailure() async {
        let viewModel = LoginViewModel()
        viewModel.email = "a@b.com"
        viewModel.password = "Passw0rd"

        await viewModel.submit(using: AuthenticationManager(
            service: AlwaysFailingAuthService(), keychain: .standard, client: APIClient()))

        XCTAssertEqual(viewModel.errorMessage, "Invalid email or password.")
        XCTAssertFalse(viewModel.isSubmitting)
    }
}

/// Fails every login with the server's real message.
final class AlwaysFailingAuthService: AuthAPIServicing {
    func register(email: String, password: String, fullName: String) async throws -> String {
        throw NetworkError.server(status: 401, message: "Invalid email or password.")
    }
    func login(email: String, password: String, mfaCode: String?) async throws -> LoginOutcome {
        throw NetworkError.server(status: 401, message: "Invalid email or password.")
    }
    func logout() async throws {}
    func forgotPassword(email: String) async throws {}
    func resetPassword(token: String, password: String) async throws {}
    func mfaSetup() async throws -> MFASetupResponse {
        MFASetupResponse(secret: "S", otpauthUrl: "otpauth://x")
    }
    func mfaVerify(code: String) async throws -> [String] { [] }
    func mfaDisable(code: String) async throws {}
}
```

- [ ] **Step 2: Run the test to verify it fails**

```bash
xcodebuild test -project NexGenStudy.xcodeproj -scheme NexGenStudy \
  -destination 'platform=iOS Simulator,name=iPhone 16' 2>&1 | tail -20
```

Expected: FAIL — `cannot find 'LoginViewModel' in scope`.

- [ ] **Step 3: Write `LoginViewModel.swift`**

```swift
import Foundation

@MainActor
final class LoginViewModel: ObservableObject {
    @Published var email = ""
    @Published var password = ""
    @Published private(set) var errorMessage: String?
    @Published private(set) var isSubmitting = false

    var canSubmit: Bool {
        !email.trimmingCharacters(in: .whitespaces).isEmpty
            && !password.trimmingCharacters(in: .whitespaces).isEmpty
            && !isSubmitting
    }

    func submit(using manager: AuthenticationManager) async {
        let trimmedEmail = email.trimmingCharacters(in: .whitespaces)
        guard EmailValidator.isValid(trimmedEmail) else {
            errorMessage = "Enter a valid email address."
            return
        }

        errorMessage = nil
        isSubmitting = true
        defer { isSubmitting = false }

        do {
            try await manager.signIn(email: trimmedEmail, password: password)
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription
                ?? "Something went wrong. Please try again."
        }
    }
}

/// Minimal structural check. The server is the authority; this only stops an
/// obviously malformed address from costing a round trip.
enum EmailValidator {
    static func isValid(_ email: String) -> Bool {
        guard let at = email.firstIndex(of: "@"), at != email.startIndex else { return false }
        let domain = email[email.index(after: at)...]
        return domain.contains(".")
            && !domain.hasPrefix(".")
            && !domain.hasSuffix(".")
            && !domain.contains("@")
    }
}
```

- [ ] **Step 4: Write `SignInView.swift`**

```swift
import SwiftUI

/// Email + password sign-in. MFA, when required, is handled by the router
/// switching to `MFAView` — this screen does not know about it.
struct SignInView: View {
    @EnvironmentObject private var authManager: AuthenticationManager
    @StateObject private var viewModel = LoginViewModel()

    let onForgotPassword: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.lg) {
            InlineErrorBanner(message: viewModel.errorMessage)

            CustomTextField(
                title: "Email",
                placeholder: "you@email.com",
                text: $viewModel.email,
                keyboard: .emailAddress,
                contentType: .username
            )

            CustomSecureField(
                title: "Password",
                placeholder: "Your password",
                text: $viewModel.password
            )

            PrimaryButton(
                title: "Sign In",
                isLoading: viewModel.isSubmitting,
                isEnabled: viewModel.canSubmit
            ) {
                Task { await viewModel.submit(using: authManager) }
            }

            Button("Forgot your password?", action: onForgotPassword)
                .font(AppFont.caption())
                .foregroundStyle(AppColor.accent)
                .frame(maxWidth: .infinity, alignment: .center)
        }
        .textInputAutocapitalization(.never)
        .autocorrectionDisabled()
    }
}

#Preview {
    SignInView(onForgotPassword: {})
        .padding()
        .background(AppColor.background)
        .environmentObject(DIContainer.shared.authManager)
}
```

- [ ] **Step 5: Run the tests to verify they pass**

```bash
xcodebuild test -project NexGenStudy.xcodeproj -scheme NexGenStudy \
  -destination 'platform=iOS Simulator,name=iPhone 16' 2>&1 | tail -20
```

Expected: `Executed 46 tests, with 0 failures`.

- [ ] **Step 6: Commit**

```bash
git add NexGenStudy/Features/Authentication NexGenStudyTests/LoginViewModelTests.swift
git commit -m "feat: add sign-in screen and view model"
```

---

### Task 13: Create-account screen

**Files:**
- Create: `NexGenStudy/Features/Authentication/ViewModels/SignupViewModel.swift`
- Create: `NexGenStudy/Features/Authentication/Views/CreateAccountView.swift`
- Test: `NexGenStudyTests/SignupViewModelTests.swift`

**Interfaces:**
- Consumes: `AuthenticationManager`, `PasswordPolicy`, `EmailValidator`, shared components.
- Produces: `@MainActor final class SignupViewModel: ObservableObject` with `@Published var fullName`, `@Published var email`, `@Published var password`, `@Published var hasAcceptedTerms`, `@Published private(set) var errorMessage: String?`, `@Published private(set) var isSubmitting: Bool`, `var canSubmit: Bool`, `func submit(using manager: AuthenticationManager) async`; and `CreateAccountView(onShowPrivacyPolicy: () -> Void)`.

- [ ] **Step 1: Write the failing test**

Create `NexGenStudyTests/SignupViewModelTests.swift`:

```swift
import XCTest
@testable import NexGenStudy

@MainActor
final class SignupViewModelTests: XCTestCase {

    private func filledViewModel() -> SignupViewModel {
        let viewModel = SignupViewModel()
        viewModel.fullName = "Alex Morgan"
        viewModel.email = "a@b.com"
        viewModel.password = "Passw0rd"
        viewModel.hasAcceptedTerms = true
        return viewModel
    }

    func testRequiresEveryFieldAndTheConsentBox() {
        let viewModel = filledViewModel()
        XCTAssertTrue(viewModel.canSubmit)

        viewModel.hasAcceptedTerms = false
        XCTAssertFalse(viewModel.canSubmit)
    }

    func testRequiresAFullNameOfAtLeastTwoCharacters() {
        let viewModel = filledViewModel()
        viewModel.fullName = "A"
        XCTAssertFalse(viewModel.canSubmit)
    }

    func testRejectsAPasswordThatFailsTheServerPolicy() async {
        let viewModel = filledViewModel()
        viewModel.password = "password"

        await viewModel.submit(using: AuthenticationManager(
            service: AlwaysFailingAuthService(), keychain: .standard, client: APIClient()))

        XCTAssertEqual(viewModel.errorMessage, "Password must include an uppercase letter.")
    }

    func testRejectsAnInvalidEmailBeforeSubmitting() async {
        let viewModel = filledViewModel()
        viewModel.email = "nope"

        await viewModel.submit(using: AuthenticationManager(
            service: AlwaysFailingAuthService(), keychain: .standard, client: APIClient()))

        XCTAssertEqual(viewModel.errorMessage, "Enter a valid email address.")
    }

    func testSurfacesTheServerMessageOnFailure() async {
        let viewModel = filledViewModel()

        await viewModel.submit(using: AuthenticationManager(
            service: AlwaysFailingAuthService(), keychain: .standard, client: APIClient()))

        XCTAssertEqual(viewModel.errorMessage, "Invalid email or password.")
    }
}
```

- [ ] **Step 2: Run the test to verify it fails**

```bash
xcodebuild test -project NexGenStudy.xcodeproj -scheme NexGenStudy \
  -destination 'platform=iOS Simulator,name=iPhone 16' 2>&1 | tail -20
```

Expected: FAIL — `cannot find 'SignupViewModel' in scope`.

- [ ] **Step 3: Write `SignupViewModel.swift`**

```swift
import Foundation

@MainActor
final class SignupViewModel: ObservableObject {
    @Published var fullName = ""
    @Published var email = ""
    @Published var password = ""
    @Published var hasAcceptedTerms = false
    @Published private(set) var errorMessage: String?
    @Published private(set) var isSubmitting = false

    var canSubmit: Bool {
        fullName.trimmingCharacters(in: .whitespaces).count >= 2
            && !email.trimmingCharacters(in: .whitespaces).isEmpty
            && !password.isEmpty
            && hasAcceptedTerms
            && !isSubmitting
    }

    func submit(using manager: AuthenticationManager) async {
        let trimmedEmail = email.trimmingCharacters(in: .whitespaces)
        let trimmedName  = fullName.trimmingCharacters(in: .whitespaces)

        guard EmailValidator.isValid(trimmedEmail) else {
            errorMessage = "Enter a valid email address."
            return
        }
        if let policyError = PasswordPolicy.validate(password) {
            errorMessage = policyError
            return
        }

        errorMessage = nil
        isSubmitting = true
        defer { isSubmitting = false }

        do {
            try await manager.signUp(email: trimmedEmail, password: password, fullName: trimmedName)
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription
                ?? "Something went wrong. Please try again."
        }
    }
}
```

- [ ] **Step 4: Write `CreateAccountView.swift`**

```swift
import SwiftUI

/// Free sign-up. The server creates the account without a session, so
/// `AuthenticationManager.signUp` signs in immediately afterwards.
struct CreateAccountView: View {
    @EnvironmentObject private var authManager: AuthenticationManager
    @StateObject private var viewModel = SignupViewModel()

    let onShowPrivacyPolicy: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.lg) {
            InlineErrorBanner(message: viewModel.errorMessage)

            CustomTextField(
                title: "Full Name",
                placeholder: "Alex Morgan",
                text: $viewModel.fullName,
                contentType: .name
            )

            CustomTextField(
                title: "Email",
                placeholder: "you@email.com",
                text: $viewModel.email,
                keyboard: .emailAddress,
                contentType: .username
            )

            CustomSecureField(
                title: "Password",
                placeholder: "Create a password",
                text: $viewModel.password,
                hint: AppConfig.passwordHint
            )

            Toggle(isOn: $viewModel.hasAcceptedTerms) {
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    Text("I agree to the Terms and Privacy Policy, and consent to my study inputs being processed by AI.")
                        .font(AppFont.caption())
                        .foregroundStyle(AppColor.dim)
                    Button("Read the privacy policy", action: onShowPrivacyPolicy)
                        .font(AppFont.caption())
                        .foregroundStyle(AppColor.accent)
                }
            }
            .tint(AppColor.accent)

            PrimaryButton(
                title: "Create Free Account",
                isLoading: viewModel.isSubmitting,
                isEnabled: viewModel.canSubmit
            ) {
                Task { await viewModel.submit(using: authManager) }
            }
        }
        .textInputAutocapitalization(.never)
        .autocorrectionDisabled()
    }
}

#Preview {
    CreateAccountView(onShowPrivacyPolicy: {})
        .padding()
        .background(AppColor.background)
        .environmentObject(DIContainer.shared.authManager)
}
```

- [ ] **Step 5: Run the tests to verify they pass**

```bash
xcodebuild test -project NexGenStudy.xcodeproj -scheme NexGenStudy \
  -destination 'platform=iOS Simulator,name=iPhone 16' 2>&1 | tail -20
```

Expected: `Executed 51 tests, with 0 failures`.

- [ ] **Step 6: Commit**

```bash
git add NexGenStudy/Features/Authentication NexGenStudyTests/SignupViewModelTests.swift
git commit -m "feat: add create-account screen and view model"
```

---

### Task 14: MFA challenge and password reset screens

**Files:**
- Create: `NexGenStudy/Features/Authentication/ViewModels/MFAViewModel.swift`
- Create: `NexGenStudy/Features/Authentication/Views/MFAView.swift`
- Create: `NexGenStudy/Features/Authentication/ViewModels/PasswordResetViewModel.swift`
- Create: `NexGenStudy/Features/Authentication/Views/ForgotPasswordView.swift`
- Test: `NexGenStudyTests/MFAViewModelTests.swift`
- Test: `NexGenStudyTests/PasswordResetViewModelTests.swift`

**Interfaces:**
- Consumes: `AuthenticationManager`, `AuthAPIServicing`, `PasswordPolicy`, `EmailValidator`.
- Produces:
  - `@MainActor final class MFAViewModel: ObservableObject` with `@Published var code`, `@Published private(set) var errorMessage: String?`, `@Published private(set) var isSubmitting: Bool`, `var canSubmit: Bool`, `func submit(using manager: AuthenticationManager) async`
  - `MFAView()`
  - `@MainActor final class PasswordResetViewModel: ObservableObject` with `@Published var email`, `@Published var token`, `@Published var newPassword`, `@Published private(set) var stage: Stage`, `@Published private(set) var errorMessage: String?`, `@Published private(set) var noticeMessage: String?`, `@Published private(set) var isSubmitting: Bool`, `enum Stage { case requestLink, enterToken, done }`, `func requestLink() async`, `func submitNewPassword() async`, `init(service: AuthAPIServicing = AuthAPIService())`
  - `ForgotPasswordView(onDone: () -> Void)`

- [ ] **Step 1: Write the failing MFA test**

Create `NexGenStudyTests/MFAViewModelTests.swift`:

```swift
import XCTest
@testable import NexGenStudy

@MainActor
final class MFAViewModelTests: XCTestCase {

    func testRequiresExactlySixDigits() {
        let viewModel = MFAViewModel()
        viewModel.code = "12345"
        XCTAssertFalse(viewModel.canSubmit)

        viewModel.code = "123456"
        XCTAssertTrue(viewModel.canSubmit)

        viewModel.code = "1234567"
        XCTAssertFalse(viewModel.canSubmit)
    }

    func testRejectsNonDigits() {
        let viewModel = MFAViewModel()
        viewModel.code = "12a456"
        XCTAssertFalse(viewModel.canSubmit)
    }

    func testSurfacesTheServerMessageWhenTheCodeIsWrong() async {
        let viewModel = MFAViewModel()
        viewModel.code = "000000"

        let manager = AuthenticationManager(
            service: AlwaysFailingAuthService(), keychain: .standard, client: APIClient())
        await viewModel.submit(using: manager)

        XCTAssertEqual(viewModel.errorMessage, "Your session has expired. Please sign in again.")
        XCTAssertFalse(viewModel.isSubmitting)
    }
}
```

The expected message is the `unauthorized` description: with no pending challenge, `submitMFACode` throws `NetworkError.unauthorized` before any network call.

- [ ] **Step 2: Write the failing password reset test**

Create `NexGenStudyTests/PasswordResetViewModelTests.swift`:

```swift
import XCTest
@testable import NexGenStudy

private final class RecordingAuthService: AuthAPIServicing {
    private(set) var forgotCalls: [String] = []
    private(set) var resetCalls: [(token: String, password: String)] = []
    var resetError: Error?

    func register(email: String, password: String, fullName: String) async throws -> String { "u1" }
    func login(email: String, password: String, mfaCode: String?) async throws -> LoginOutcome {
        .mfaRequired
    }
    func logout() async throws {}
    func forgotPassword(email: String) async throws { forgotCalls.append(email) }
    func resetPassword(token: String, password: String) async throws {
        resetCalls.append((token, password))
        if let resetError { throw resetError }
    }
    func mfaSetup() async throws -> MFASetupResponse {
        MFASetupResponse(secret: "S", otpauthUrl: "otpauth://x")
    }
    func mfaVerify(code: String) async throws -> [String] { [] }
    func mfaDisable(code: String) async throws {}
}

@MainActor
final class PasswordResetViewModelTests: XCTestCase {

    func testRequestLinkAlwaysShowsTheSameNeutralNotice() async {
        let service = RecordingAuthService()
        let viewModel = PasswordResetViewModel(service: service)
        viewModel.email = "a@b.com"

        await viewModel.requestLink()

        XCTAssertEqual(service.forgotCalls, ["a@b.com"])
        XCTAssertEqual(viewModel.stage, .enterToken)
        XCTAssertEqual(viewModel.noticeMessage,
                       "If an account exists with that email, a reset link has been sent.")
    }

    func testRequestLinkRejectsAnInvalidEmailWithoutCallingTheServer() async {
        let service = RecordingAuthService()
        let viewModel = PasswordResetViewModel(service: service)
        viewModel.email = "nope"

        await viewModel.requestLink()

        XCTAssertTrue(service.forgotCalls.isEmpty)
        XCTAssertEqual(viewModel.errorMessage, "Enter a valid email address.")
        XCTAssertEqual(viewModel.stage, .requestLink)
    }

    func testSubmitNewPasswordEnforcesTheServerPolicy() async {
        let service = RecordingAuthService()
        let viewModel = PasswordResetViewModel(service: service)
        viewModel.token = "jwt"
        viewModel.newPassword = "short"

        await viewModel.submitNewPassword()

        XCTAssertTrue(service.resetCalls.isEmpty)
        XCTAssertEqual(viewModel.errorMessage, "Password must be at least 8 characters.")
    }

    func testSubmitNewPasswordSucceedsAndReachesDone() async {
        let service = RecordingAuthService()
        let viewModel = PasswordResetViewModel(service: service)
        viewModel.token = "jwt"
        viewModel.newPassword = "Passw0rd"

        await viewModel.submitNewPassword()

        XCTAssertEqual(service.resetCalls.count, 1)
        XCTAssertEqual(service.resetCalls[0].token, "jwt")
        XCTAssertEqual(viewModel.stage, .done)
    }

    func testExpiredTokenSurfacesTheServerMessage() async {
        let service = RecordingAuthService()
        service.resetError = NetworkError.validation(["Invalid or expired reset link."])
        let viewModel = PasswordResetViewModel(service: service)
        viewModel.token = "stale"
        viewModel.newPassword = "Passw0rd"

        await viewModel.submitNewPassword()

        XCTAssertEqual(viewModel.errorMessage, "Invalid or expired reset link.")
        XCTAssertEqual(viewModel.stage, .enterToken)
    }
}
```

- [ ] **Step 3: Run the tests to verify they fail**

```bash
xcodebuild test -project NexGenStudy.xcodeproj -scheme NexGenStudy \
  -destination 'platform=iOS Simulator,name=iPhone 16' 2>&1 | tail -20
```

Expected: FAIL — `cannot find 'MFAViewModel' in scope` and `cannot find 'PasswordResetViewModel' in scope`.

- [ ] **Step 4: Write `MFAViewModel.swift`**

```swift
import Foundation

@MainActor
final class MFAViewModel: ObservableObject {
    @Published var code = ""
    @Published private(set) var errorMessage: String?
    @Published private(set) var isSubmitting = false

    var canSubmit: Bool {
        code.count == 6
            && code.allSatisfy(\.isNumber)
            && !isSubmitting
    }

    func submit(using manager: AuthenticationManager) async {
        errorMessage = nil
        isSubmitting = true
        defer { isSubmitting = false }

        do {
            try await manager.submitMFACode(code)
        } catch {
            code = ""
            errorMessage = (error as? LocalizedError)?.errorDescription
                ?? "That code wasn't accepted. Please try again."
        }
    }
}
```

- [ ] **Step 5: Write `MFAView.swift`**

```swift
import SwiftUI

/// Second factor. The server treats this as a re-submission of the original
/// login, so `AuthenticationManager` replays the held credentials with the code.
struct MFAView: View {
    @EnvironmentObject private var authManager: AuthenticationManager
    @StateObject private var viewModel = MFAViewModel()
    @FocusState private var isCodeFocused: Bool

    var body: some View {
        VStack(spacing: Spacing.xl) {
            NexGenLogoMark()

            VStack(spacing: Spacing.sm) {
                Text("Two-factor authentication")
                    .font(AppFont.title())
                    .foregroundStyle(AppColor.text)
                Text("Enter the 6-digit code from your authenticator app.")
                    .font(AppFont.caption())
                    .foregroundStyle(AppColor.dim)
                    .multilineTextAlignment(.center)
            }

            InlineErrorBanner(message: viewModel.errorMessage)

            TextField("000000", text: $viewModel.code)
                .font(.system(size: 28, weight: .regular, design: .monospaced))
                .kerning(8)
                .multilineTextAlignment(.center)
                .keyboardType(.numberPad)
                .textContentType(.oneTimeCode)
                .focused($isCodeFocused)
                .padding(Spacing.lg)
                .background(AppColor.surface)
                .clipShape(RoundedRectangle(cornerRadius: Radius.md))
                .overlay(
                    RoundedRectangle(cornerRadius: Radius.md)
                        .stroke(AppColor.borderMid, lineWidth: 1)
                )
                .onChange(of: viewModel.code) { _, newValue in
                    viewModel.code = String(newValue.filter(\.isNumber).prefix(6))
                }

            PrimaryButton(
                title: "Verify",
                isLoading: viewModel.isSubmitting,
                isEnabled: viewModel.canSubmit
            ) {
                Task { await viewModel.submit(using: authManager) }
            }

            Button("Cancel") { authManager.cancelMFAChallenge() }
                .font(AppFont.caption())
                .foregroundStyle(AppColor.muted)
        }
        .padding(Spacing.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppColor.backgroundGradient.ignoresSafeArea())
        .onAppear { isCodeFocused = true }
    }
}

#Preview {
    MFAView().environmentObject(DIContainer.shared.authManager)
}
```

- [ ] **Step 6: Write `PasswordResetViewModel.swift`**

```swift
import Foundation

@MainActor
final class PasswordResetViewModel: ObservableObject {

    enum Stage: Equatable {
        case requestLink
        case enterToken
        case done
    }

    @Published var email = ""
    @Published var token = ""
    @Published var newPassword = ""
    @Published private(set) var stage: Stage = .requestLink
    @Published private(set) var errorMessage: String?
    @Published private(set) var noticeMessage: String?
    @Published private(set) var isSubmitting = false

    private let service: AuthAPIServicing

    init(service: AuthAPIServicing = AuthAPIService()) {
        self.service = service
    }

    func requestLink() async {
        let trimmed = email.trimmingCharacters(in: .whitespaces)
        guard EmailValidator.isValid(trimmed) else {
            errorMessage = "Enter a valid email address."
            return
        }

        errorMessage = nil
        isSubmitting = true
        defer { isSubmitting = false }

        do {
            try await service.forgotPassword(email: trimmed)
            // The server answers 200 whether or not the account exists, to stop
            // email enumeration. The UI must not reveal more than that.
            noticeMessage = "If an account exists with that email, a reset link has been sent."
            stage = .enterToken
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription
                ?? "Something went wrong. Please try again."
        }
    }

    func submitNewPassword() async {
        if let policyError = PasswordPolicy.validate(newPassword) {
            errorMessage = policyError
            return
        }

        errorMessage = nil
        isSubmitting = true
        defer { isSubmitting = false }

        do {
            try await service.resetPassword(token: token.trimmingCharacters(in: .whitespaces),
                                            password: newPassword)
            noticeMessage = "Password updated. You can sign in now."
            stage = .done
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription
                ?? "Something went wrong. Please try again."
        }
    }
}
```

- [ ] **Step 7: Write `ForgotPasswordView.swift`**

```swift
import SwiftUI

/// Two-stage reset: request the emailed link, then paste the token it carries.
/// A universal link would remove the paste step; deliberately deferred.
struct ForgotPasswordView: View {
    @StateObject private var viewModel = PasswordResetViewModel()

    let onDone: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.lg) {
            Text("Reset your password")
                .font(AppFont.title())
                .foregroundStyle(AppColor.text)

            InlineErrorBanner(message: viewModel.errorMessage)

            if let notice = viewModel.noticeMessage {
                Text(notice)
                    .font(AppFont.caption())
                    .foregroundStyle(AppColor.dim)
            }

            switch viewModel.stage {
            case .requestLink:
                CustomTextField(
                    title: "Email",
                    placeholder: "you@email.com",
                    text: $viewModel.email,
                    keyboard: .emailAddress,
                    contentType: .username
                )
                PrimaryButton(title: "Send reset link",
                              isLoading: viewModel.isSubmitting) {
                    Task { await viewModel.requestLink() }
                }

            case .enterToken:
                CustomTextField(
                    title: "Reset token",
                    placeholder: "Paste the token from the email",
                    text: $viewModel.token,
                    hint: "The link is valid for one hour."
                )
                CustomSecureField(
                    title: "New password",
                    placeholder: "Create a new password",
                    text: $viewModel.newPassword,
                    hint: AppConfig.passwordHint
                )
                PrimaryButton(title: "Update password",
                              isLoading: viewModel.isSubmitting) {
                    Task { await viewModel.submitNewPassword() }
                }

            case .done:
                PrimaryButton(title: "Back to sign in", action: onDone)
            }

            Button("Cancel", action: onDone)
                .font(AppFont.caption())
                .foregroundStyle(AppColor.muted)
                .frame(maxWidth: .infinity, alignment: .center)
        }
        .padding(Spacing.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(AppColor.backgroundGradient.ignoresSafeArea())
        .textInputAutocapitalization(.never)
        .autocorrectionDisabled()
    }
}

#Preview {
    ForgotPasswordView(onDone: {})
}
```

- [ ] **Step 8: Run the tests to verify they pass**

```bash
xcodebuild test -project NexGenStudy.xcodeproj -scheme NexGenStudy \
  -destination 'platform=iOS Simulator,name=iPhone 16' 2>&1 | tail -20
```

Expected: `Executed 59 tests, with 0 failures`.

- [ ] **Step 9: Commit**

```bash
git add NexGenStudy/Features/Authentication NexGenStudyTests/MFAViewModelTests.swift NexGenStudyTests/PasswordResetViewModelTests.swift
git commit -m "feat: add MFA challenge and password reset screens"
```

---

### Task 15: App shell, splash and router

**Files:**
- Create: `NexGenStudy/App/AppState.swift`
- Create: `NexGenStudy/App/SplashScreenView.swift`
- Create: `NexGenStudy/App/ContentView.swift`
- Create: `NexGenStudy/Features/Authentication/Views/AuthenticationView.swift`
- Create: `NexGenStudy/Features/Tools/Views/ToolGridPlaceholderView.swift`
- Modify: `NexGenStudy/App/NexGenStudyApp.swift`
- Test: `NexGenStudyTests/AppStateTests.swift`

**Interfaces:**
- Consumes: `DIContainer`, `AuthenticationManager`, all authentication views.
- Produces: `@MainActor final class AppState: ObservableObject` with `@Published var showSplash: Bool` and `func bootstrap()`; `ContentView()`; `AuthenticationView()`; `SplashScreenView()`; `ToolGridPlaceholderView()` — replaced by the real grid in the P2 plan.

- [ ] **Step 1: Write the failing test**

Create `NexGenStudyTests/AppStateTests.swift`:

```swift
import XCTest
@testable import NexGenStudy

@MainActor
final class AppStateTests: XCTestCase {
    func testSplashIsShownBeforeBootstrap() {
        let state = AppState(authManager: DIContainer.shared.authManager)
        XCTAssertTrue(state.showSplash)
    }

    func testBootstrapWithoutAStoredTokenLeavesTheUserSignedOut() {
        KeychainHelper.standard.delete(AppConstants.Keychain.accessToken)
        let manager = DIContainer.shared.authManager
        manager.signOutForTesting()

        let state = AppState(authManager: manager)
        state.bootstrap()

        XCTAssertEqual(manager.state, .unauthenticated)
    }
}
```

- [ ] **Step 2: Run the test to verify it fails**

```bash
xcodebuild test -project NexGenStudy.xcodeproj -scheme NexGenStudy \
  -destination 'platform=iOS Simulator,name=iPhone 16' 2>&1 | tail -20
```

Expected: FAIL — `cannot find 'AppState' in scope`.

- [ ] **Step 3: Write `AppState.swift`**

```swift
import SwiftUI

/// Top-level observable state shared through the environment.
@MainActor
final class AppState: ObservableObject {
    @Published var authManager: AuthenticationManager
    @Published var showSplash = true

    init(authManager: AuthenticationManager = DIContainer.shared.authManager) {
        self.authManager = authManager
    }

    func bootstrap() {
        authManager.restoreSession()
    }
}
```

- [ ] **Step 4: Write `SplashScreenView.swift`**

```swift
import SwiftUI

/// Brief brand screen shown while the stored session is validated.
struct SplashScreenView: View {
    var body: some View {
        VStack(spacing: Spacing.lg) {
            NexGenLogoMark(size: 72)
            Text("NexGen Study")
                .font(AppFont.title())
                .foregroundStyle(AppColor.text)
            Text("Your AI academic companion")
                .font(AppFont.caption())
                .foregroundStyle(AppColor.muted)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppColor.backgroundGradient.ignoresSafeArea())
    }
}

#Preview {
    SplashScreenView()
}
```

- [ ] **Step 5: Write `AuthenticationView.swift`**

```swift
import SwiftUI

/// Sign in / sign up tabs, plus the password reset sheet.
struct AuthenticationView: View {
    private enum Tab: String, CaseIterable {
        case signIn = "Sign In"
        case signUp = "Free Sign Up"
    }

    @State private var tab: Tab = .signUp
    @State private var isShowingPasswordReset = false

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.xl) {
                VStack(spacing: Spacing.sm) {
                    NexGenLogoMark(size: 56)
                    Text("NexGen Study")
                        .font(AppFont.title())
                        .foregroundStyle(AppColor.text)
                    Text("AI study notes, essays, flashcards and research support.")
                        .font(AppFont.caption())
                        .foregroundStyle(AppColor.dim)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, Spacing.xxl)

                Picker("", selection: $tab) {
                    ForEach(Tab.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)

                switch tab {
                case .signIn:
                    SignInView { isShowingPasswordReset = true }
                case .signUp:
                    CreateAccountView { isShowingPasswordReset = true }
                }
            }
            .padding(Spacing.xl)
        }
        .background(AppColor.backgroundGradient.ignoresSafeArea())
        .sheet(isPresented: $isShowingPasswordReset) {
            ForgotPasswordView { isShowingPasswordReset = false }
        }
    }
}

#Preview {
    AuthenticationView().environmentObject(DIContainer.shared.authManager)
}
```

The sign-up screen's "read the privacy policy" action currently opens the same reset sheet placeholder; the real privacy policy screen lands in the P6 plan. Wire it to `isShowingPasswordReset = true` only if no better target exists yet — otherwise leave the closure empty and add a `// P6: open PrivacyPolicyView` comment.

- [ ] **Step 6: Write `ToolGridPlaceholderView.swift`**

```swift
import SwiftUI

/// Stands in for the real tool grid until the P2 plan replaces it.
struct ToolGridPlaceholderView: View {
    @EnvironmentObject private var authManager: AuthenticationManager

    var body: some View {
        VStack(spacing: Spacing.lg) {
            Text("Signed in as")
                .font(AppFont.caption())
                .foregroundStyle(AppColor.muted)
            Text(authManager.currentUser?.email ?? "—")
                .font(AppFont.headline())
                .foregroundStyle(AppColor.text)
            Text("Plan: \(authManager.currentUser?.plan.displayName ?? "—")")
                .font(AppFont.caption())
                .foregroundStyle(AppColor.accent)

            Button("Sign out") { Task { await authManager.signOut() } }
                .font(AppFont.callout())
                .foregroundStyle(AppColor.danger)
                .padding(.top, Spacing.xl)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppColor.backgroundGradient.ignoresSafeArea())
    }
}
```

- [ ] **Step 7: Write `ContentView.swift`**

```swift
import SwiftUI

/// Root router: splash, then either the auth flow, the MFA challenge, or the
/// signed-in experience.
struct ContentView: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var authManager: AuthenticationManager

    var body: some View {
        ZStack {
            AppColor.background.ignoresSafeArea()

            if appState.showSplash {
                SplashScreenView()
                    .transition(.opacity)
            } else {
                switch authManager.state {
                case .authenticated:
                    ToolGridPlaceholderView()
                        .transition(.opacity)
                case .mfaChallenge:
                    MFAView()
                        .transition(.opacity)
                default:
                    AuthenticationView()
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
        }
        .animation(.easeInOut(duration: 0.35), value: appState.showSplash)
        .animation(.easeInOut(duration: 0.35), value: authManager.state)
        .onAppear {
            appState.bootstrap()
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
                withAnimation { appState.showSplash = false }
            }
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(AppState())
        .environmentObject(DIContainer.shared.authManager)
}
```

- [ ] **Step 8: Rewrite `NexGenStudyApp.swift`**

```swift
import SwiftUI

/// Application entry point.
@main
struct NexGenStudyApp: App {
    @StateObject private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
                .environmentObject(appState.authManager)
                .preferredColorScheme(.dark)
                .tint(AppColor.accent)
        }
    }
}
```

- [ ] **Step 9: Run the tests to verify they pass**

```bash
xcodebuild test -project NexGenStudy.xcodeproj -scheme NexGenStudy \
  -destination 'platform=iOS Simulator,name=iPhone 16' 2>&1 | tail -20
```

Expected: `Executed 61 tests, with 0 failures`.

- [ ] **Step 10: Verify the app launches and routes correctly**

```bash
xcodebuild build -project NexGenStudy.xcodeproj -scheme NexGenStudy \
  -destination 'platform=iOS Simulator,name=iPhone 16' 2>&1 | tail -5
xcrun simctl boot "iPhone 16" 2>/dev/null || true
open -a Simulator
```

Install and launch from Xcode, then confirm by hand: splash appears, then the sign-up form; switching the segmented control shows the sign-in form; submitting an unknown email shows an inline error rather than a crash or a blank screen.

- [ ] **Step 11: Commit**

```bash
git add NexGenStudy/App NexGenStudy/Features NexGenStudyTests/AppStateTests.swift
git commit -m "feat: add app shell, splash screen and authentication router"
```

---

### Task 16: Refresh the knowledge graph

**Files:**
- Create: `NexGenStudy-IOS/graphify-out/` (generated)

**Interfaces:**
- Consumes: every Swift file written above.
- Produces: `graphify-out/graph.json` and `graphify-out/GRAPH_REPORT.md` for the new project.

- [ ] **Step 1: Build the graph**

```bash
cd /Users/rishinandan/Documents/NexGen/NexGenStudy-IOS
graphify update .
```

Expected: a `graphify-out/` directory containing `graph.json` and `GRAPH_REPORT.md`. Until Swift files exist, `graphify update` reports "No code files found" — by this task there are around thirty, so it produces a real graph.

- [ ] **Step 2: Confirm the graph is non-empty**

```bash
cd /Users/rishinandan/Documents/NexGen/NexGenStudy-IOS
ls graphify-out
head -30 graphify-out/GRAPH_REPORT.md
```

Expected: the report lists nodes for `AuthenticationManager`, `APIClient`, and `AuthAPIService` among others.

- [ ] **Step 3: Commit**

```bash
git add graphify-out
git commit -m "chore: build knowledge graph for the iOS project"
```

---

## Phase exit criteria

P0 and P1 are complete when:

1. `xcodebuild test` reports `** TEST SUCCEEDED **` with 61 tests passing.
2. A new account can be created against the live API and lands on the signed-in placeholder screen showing the correct email and plan.
3. Force-quitting and relaunching restores the session without a second sign-in.
4. An account with MFA enabled routes to `MFAView` and completes with a valid code.
5. `graphify-out/GRAPH_REPORT.md` exists and lists the new Swift nodes.

## What comes next

The remaining phases each get their own plan document, written immediately before the phase is executed so it can account for what the previous phase actually produced:

- **P2** — catalog converter script, `ToolCatalog.json`, `PromptTemplate`, tool grid, subtool list, generic form renderer. Replaces `ToolGridPlaceholderView`.
- **P3** — `AIAPIService`, generation, `OutputView`, markdown and XAI rendering, usage pill.
- **P4** — flashcard deck, PDF/DOCX/PPTX export, file upload text extraction.
- **P5** — `apple-verify` route in the Express app, StoreKit `SubscriptionManager`, upgrade wall.
- **P6** — settings, MFA management, AI consent, privacy policy, data export, account deletion.
- **P7** — assets, app icon, App Store metadata, submission prep.
