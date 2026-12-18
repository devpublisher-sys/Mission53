# Mission53 development instructions

## Scope
Native SwiftUI iPhone/iPad app, iOS 17 minimum, SwiftData, Swift Charts, MVVM/Observation. No framework dependencies or mandatory network, accounts, trackers or subscription. Preserve local-first data and dark charcoal/olive/lime styling.

## Workflow
- Open Mission53.xcodeproj in Xcode; choose the shared Mission53 scheme.
- Run build and tests on a simulator before claiming compilation. Use a real device to check notifications and persistence.
- Keep app files modular: App, Models, Data, ViewModels, Views, Services, DesignSystem.
- Keep exercise IDs stable; use model versioning and migration tests before modifying persisted schema. Do not delete stores to recover from errors.
- Use SwiftData for local data; validate numeric entries, handle save errors, protect personal exports and avoid logging sensitive records.
- HealthKit, CloudKit, biometrics, Apple Watch and Android are future/optional, never assumed enabled.
- Preserve the joint-friendly 28-day training seed. Progression must require readiness and respect exclusions. Do not add unsolicited clinical targets or hardcode personal health details. No penalty for rest.
- Keep clinician clearance guidance, emergency stop guidance and alternatives visible. No diagnosis or promises of results.
- Use real exercise artwork only after reviewing accuracy and licensing; the current SF Symbols are placeholders.
- Add unit and UI tests with changes. Validate VoiceOver, Dynamic Type, iPad layouts, no network operation, date handling, exports and disk persistence.
- Next priorities: resumable draft sessions, per-set structured logs, backup/restore integration and failure-path tests, editing measurements, configurable unit/date handling, onboarding UX, reminder status, optional biometric protection, optional authorized HealthKit, accessibility review, App Store privacy disclosures.
- Do not claim that a feature is finished without evidence; report the exact Xcode version, device/simulator and test results.
