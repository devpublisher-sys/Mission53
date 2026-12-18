# Mission 53
Strength. Discipline. Longevity.

A native iPhone and iPad starter project. Opens directly in Xcode without a project generator, Flutter or package dependencies.

## Start on your Mac
1. Extract the entire archive into a writable folder. Keep the Xcode project and source folders together.
2. Open Mission53.xcodeproj. Choose the Mission53 shared scheme and an installed iPhone or iPad simulator (iOS 17 or later). Xcode 15+ is required; use a currently supported version for distribution.
3. Run Product > Run (Command-R). Select "Set up my mission." Review Profile and enter your own measurements and limitations. The initial age is 53; no personal medical history, weight or body fat is preloaded.
4. Before training, review clinician clearance and exercise exclusions. In the app, calendar days are sequential missions, not automatic calendar-date assignments. Recovery days may be recorded without exercise.
5. For an actual device, select your team under Signing & Capabilities and choose a unique bundle ID if necessary. Run on the device.
6. Run Product > Test (Command-U).

Example Mac terminal commands:
```sh
xcodebuild -list -project Mission53.xcodeproj
xcodebuild -showdestinations -project Mission53.xcodeproj -scheme Mission53
# Substitute an installed destination listed above:
xcodebuild -project Mission53.xcodeproj -scheme Mission53 -destination 'platform=iOS Simulator,name=iPhone 16' test
```

## Implemented starter scope
- Dashboard, today's next unresolved mission, phased calendar and recovery/partial/rest status.
- 28-day joint-friendly program, 16 movement entries, weekly optional repetition/duration targets, searchable exercise library, technique, alternatives, SF Symbol placeholders.
- Guided sessions: pause/resume elapsed time, 60-second rest, actual aggregate reps/seconds and sets, skip/substitute, pain and notes; completion stored to disk through SwiftData. Restrictions prevent selection of excluded exercises. Exercise timing is manual logging (no automatic timed-exercise countdown yet).
- Measurement forms and history: weight, body fat, circumferences, resting pulse, blood pressure, sleep, walking duration/distance, pain, energy, notes. Swift Charts trend views and training minutes, BMI and lean-mass estimates. Imperial storage with metric display.
- Profile, permission-based local reminder, CSV export, JSON backup/restore and explicit history deletion. No account, HealthKit entitlement, network, iCloud or third-party dependencies.
- Tests for plan logic, timer, exclusions, metric validation, CSV, backup round-trip and disk-backed persistence, plus simulator launch/navigation smoke test.

## Design
Charcoal #151B20, panel #252E34, olive #78874B, lime #C2D54B. Dark-first design with system typography, native tab navigation, scalable labels and an original app icon. Real exercise illustration assets are not included.

## Important limitations / roadmap
- This is a starter, not a clinically validated or App Store-ready product. The program uses previous weekly schedule with conservative targets from the original routine. Default one set and week-one dose; later optional increases require acknowledgment. Adjustments do not replace clinical advice.
- A saved day has one editable-by-replacement session record. Partial records persist but an in-progress draft does not survive app termination. Aggregate exercise details are text, not separate rep-by-rep records. Calendar is sequential; no automatic rescheduling.
- A recovery or adapted-rest record advances the sequence, but is not marked as a completed workout. A rest day is not a failure.
- 90-day framework is a roadmap only; days 29–90 are intentionally not prescribed. No automatic advanced conditioning.
- CSV is a reporting export. JSON backup includes profile and logs, with version/number validation, destructive-replacement confirmation, and clearance reset. Full reset/profile deletion, per-record edit/delete, encryption/biometric lock, iCloud, HealthKit, Apple Watch, widgets, Live Activities, audio/vibration, light theme, achievements and additional analytics remain future work. No HealthKit data is accessed. Device OS protections apply; no custom database encryption has been implemented.
- Profile duration preference is informational. Reminder status/time are not displayed from pending requests after relaunch. App remains useful without reminders.
- Validated December 17, 2026 with Xcode 27.2 (27B52): Debug simulator build and all six unit tests plus one UI smoke test passed on iPhone 18 Pro / iOS 27.2. The app was separately installed and launched in the simulator. See VALIDATION.md for the two compiler fixes, evidence, reproduction commands and remaining gaps, including real-device notifications, accessibility, iPad and iOS 17 runtime checks.

## Safety references
American Heart Association: https://www.heart.org/en/health-topics/cardiac-rehab/getting-physically-active/develop-a-physical-activity-plan-for-you
Apple SwiftData: https://developer.apple.com/documentation/swiftdata

## Architecture
Models are SwiftData classes. TrainingPlan is immutable seed content. WorkoutViewModel uses Observation to track session state. Views use SwiftUI and Swift Charts, and ExportService serializes CSV. AGENTS.md contains the ongoing Codex engineering rules.
