# Validation report

Validated December 17, 2026: Xcode 27.2 (27B52), iPhone Simulator SDK 27.2, Debug, arm64, shared Mission53 scheme, iOS deployment target 17.0.

Working copy: Mission53/ in the coding workspace, copied from /Users/zeph/Downloads/Mission53. The supplied Downloads project was not modified.

## Changes

- Mission53/Views/ProgressView.swift: explicitly type the latest chart value as Double. The original expression inferred Any and failed compilation at multiplication.
- Mission53Tests/TrainingTests.swift: qualify Mission53.Measurement in the persistent-store fetch descriptor to resolve ambiguity with Foundation.Measurement.
- Update README and this report to replace the previous Linux-only validation status; retain build/test evidence in ValidationArtifacts/.

No persisted schema, exercise IDs, 28-day program, readiness rules, safety text, colors, dependencies, entitlements or privacy behavior changed. No additional features were added. Existing XCTest suites were retained; these fixes resolve compilation without changing runtime logic.

## Actual results

| Check | Result |
|---|---|
| Original build/test with service access | Failed: Progress view type inference and ambiguous Measurement; tests did not execute |
| Corrected Debug app build | PASS, xcodebuild exit 0 |
| Corrected unit suite | PASS: 6 tests, 0 failures, 0.029 seconds |
| Corrected UI suite | PASS: 1 test, 0 failures, 23.063 seconds |
| Entire test action | TEST SUCCEEDED, exit 0; 64.854 seconds including simulator preparation |
| Separate simulator launch | PASS: installed and launched com.mission53.app, PID 88276 |
| Existing Python structure validator | PASS: all source references, scheme, asset metadata, 16 unique exercises and 28 mission days |

Destination: iPhone 18 Pro, iOS 27.2, UUID 3403ABCA-84B0-4E57-81C0-6B55C7233992. Xcode may run tests on temporary clones; the app was separately installed and launched on the base simulator afterward.

Unit tests executed: testBackupRoundTrip, testConservativeProgressionAndRestrictions, testMetricValidationAndExport, testPersistentRoundTrip, testScheduleAndLibrary, testTimerAndRestPause. The disk persistence test saves profile restrictions, a measurement and a workout to a temporary disk-backed store, reopens it and verifies them. It removes only its temporary test directory.

UI test executed: testLaunchAndNavigation. It creates the default profile if needed, visits Calendar, Exercises and Progress, terminates and relaunches the app, then verifies the Mission tab exists. This is a smoke test, not full workflow coverage.

## Reproduction

From this project directory, using an available simulator UUID on your Mac:

```sh
xcodebuild -version
python3 scripts/validate_project.py
xcodebuild -project Mission53.xcodeproj -scheme Mission53 -destination 'platform=iOS Simulator,id=3403ABCA-84B0-4E57-81C0-6B55C7233992' -derivedDataPath /private/tmp/Mission53Derived CODE_SIGNING_ALLOWED=NO build
xcodebuild -project Mission53.xcodeproj -scheme Mission53 -destination 'platform=iOS Simulator,id=3403ABCA-84B0-4E57-81C0-6B55C7233992' -derivedDataPath /private/tmp/Mission53Derived -resultBundlePath /private/tmp/Mission53-repeat-tests.xcresult CODE_SIGNING_ALLOWED=NO test
```

Use a fresh result-bundle path for each run. Simulator builds used signing disabled; device signing and distribution were not validated.

## Tooling and warnings

The connected Xcode window was a Files workspace with no schemes. The Xcode BuildProject request did not return a build result and was cancelled. Opening the copied project through Launch Services also failed. Actual results above therefore come from the installed toolchain via explicit xcodebuild commands.

The first sandboxed CLI attempt could not reach CoreSimulator or expand Swift macros. Host service access resolved these environment errors and exposed the two source errors fixed above. No persistence code or macros were removed to bypass the sandbox.

The successful test build emitted App Intents metadata-extraction warnings because the app/tests have no AppIntents framework dependency. Test logs also contain debugger-version lookup messages; these did not prevent all seven tests passing.

Full build/test logs are retained under ValidationArtifacts/. The original failed test result bundle is /private/tmp/Mission53-tests.xcresult; the successful bundle is /private/tmp/Mission53-fixed-tests.xcresult. Temporary result bundles may be removed by the OS.

## Outstanding validation and implementation limits

- Real-device notification permission/delivery, persistence, signing and distribution remain unverified.
- iOS 17 runtime compatibility, iPad layouts, VoiceOver, large Dynamic Type and a formal contrast audit remain unverified.
- No airplane-mode/network instrumentation run was performed. Source inspection found local SwiftData, local notifications and system file import/export, with no mandatory account/network or third-party dependencies.
- Backup serialization round-trip and CSV escaping passed unit tests; backup restore replacement/rollback, malformed/oversized import paths and sharing privacy still need end-to-end tests.
- Full workout logging/replacement, measurement entry validation, date/locale/time-zone boundaries, reminder denial and disk-save failure paths need broader automated coverage.
- Existing roadmap remains: resumable draft sessions, structured per-set logs, measurement editing and reminder status after relaunch. Future persisted schema changes require versioning and migration tests.

## Simulator visual inspection

Used the device-interaction skill for screenshot/hierarchy and touch verification after the separate simulator launch. All five tabs responded and displayed expected screens. A synthetic 180 lb measurement was saved; Progress displayed 180.0 lb and a chart point, and Dashboard updated. This exercised the Progress code affected by the type annotation. Clinician clearance remained off and readiness guidance remained visible. No crashes or overlapping text were observed in standard portrait screens checked.

Existing usability issue: Profile height and target-weight fields display bare 0 values without persistent visible labels when numeric content replaces their prompts. This was documented rather than expanding the build-fix scope.

Chart, Profile issue and final Dashboard screenshots and UI hierarchies are retained under ValidationArtifacts/. The standalone interaction tool reported NotRun because launch was performed externally using simctl; the captures showed the live app process. The interaction session was closed, leaving the app on the Mission tab. The simulator contains only a default test profile and synthetic measurement from this check.

These checks do not establish clinical validation or App Store readiness.
