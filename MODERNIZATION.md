# GnuCash Mobile — Modernization Plan

Status: Static audit completed ([AUDIT.md](AUDIT.md)); toolchain/source migration compiled and analyzed with tests passing ([BUILD.md](BUILD.md)); workflow integrity, signing, security and runtime validation pending.
Initial milestone: Android 17 stabilization.

## Objective

Restore the existing Flutter application to a secure, stable, maintainable state on Android 17 (API 37), with the smallest justified changes. GnuCash Desktop remains the authoritative ledger. The mobile application imports an account tree, records transactions offline, and exports GnuCash-compatible CSV. It is not a replacement accounting engine.

## Governing decisions

1. **Modern Android baseline.** Target Android 17 (API 37), not merely installation compatibility. Use a supported stable Flutter/Dart toolchain and compatible Android SDK, Gradle, Android Gradle Plugin, Kotlin and JDK versions. Resolve and pin tested versions rather than guessing or indiscriminately upgrading dependencies.
2. **Minimum viable modernization.** Preserve existing features, workflows, user experience, package identity and CSV interoperability wherever practical. Limit changes to compatibility, security, stability and data integrity. Avoid unrelated refactoring.
3. **Financial data integrity.** Never report successful persistence or export before the operation completes successfully. Disable automatic deletion on export until safe behavior is demonstrated and explicitly reviewed. Export is not confirmation of successful desktop import. Preserve existing user data and make destructive operations explicit.
4. **Android-first, not Android-only.** Preserve the benefits of Flutter across Android, iOS and iPadOS. Do not introduce unnecessary friction or barriers to future Apple feature parity. Prefer maintained cross-platform dependencies, shared Dart business logic and common interfaces for unavoidable native functionality. Preserve the iOS project, platform-neutral tests and responsive layouts. Apple builds and runtime validation are deferred, not architectural compatibility.

## Scope

In scope: toolchain migration, Dart null safety, removed APIs, dependency security review, Android permissions and storage compatibility, existing workflow defects affecting security or reliability, focused regression tests, and an installable Android release candidate.

Out of scope: new features, UI redesign, desktop feature parity, GnuCash API or server redesign, cloud synchronization services, accounting engine replacement, web/desktop Flutter targets, and unrelated architectural changes. No licensing change is proposed.

## Preliminary baseline (static inspection)

| Component | Existing configuration |
| --- | --- |
| Dart SDK | >=2.7.0 <3.0.0 |
| Android compile / target SDK | 29 / 32 |
| Android minimum SDK | 16 |
| Android Gradle Plugin | 4.0.0 |
| Gradle | 6.1.1 |
| Kotlin | 1.3.50 |

Sources: pubspec.yaml, android/app/build.gradle, android/build.gradle, android/settings.gradle, android/gradle/wrapper/gradle-wrapper.properties and AndroidManifest.xml.

Known risks requiring investigation or remediation:
- Legacy Gradle integration, Android application embedding references, obsolete Flutter APIs and pre-null-safety Dart.
- Unawaited writes/deletes and asynchronous success notifications in account and transaction providers.
- Transaction deletion uses substring matching and writes a Dart list representation rather than valid CSV; use exact IDs and CSV-aware processing.
- Missing account files, malformed imports, canceled pickers, invalid amounts and stale favorite accounts need safe handling.
- Direct external filesystem export may fail under modern scoped storage; prefer platform-supported document selection and writing without broad storage permissions.
- Existing tests are sparse; the widget test is commented out.
- Review transaction identifiers, amount precision, backup behavior, logging of financial data and dependency advisories; fix material defects without unnecessary schema changes.

These are static findings, not confirmed runtime results or a complete security audit.

## Implementation sequence

### 1. Establish baseline
- Inventory source, dependencies, lockfile, native configuration, data formats and existing behavior.
- Record toolchain versions and available build/test results; document failures rather than masking them.
- Use synthetic GnuCash fixtures; never commit real financial data, credentials or signing keys.

### 2. Restore build compatibility
- Migrate to sound null safety and supported Flutter APIs.
- Modernize Android build configuration and embedding; compile and target API 37 using compatible supported tools.
- Review minimum SDK implications and document any necessary increase.
- Update only dependencies necessary for compatibility, security or reliability; retain a reproducible lockfile.
- Preserve Apple platform configuration and verify dependency support for iOS/iPadOS.

### 3. Stabilize existing workflows
- Validate imports before replacing persisted data; handle missing files and cancellation normally.
- Await persistence, propagate failures, serialize conflicting writes and use atomic replacement or equivalent recovery-safe techniques where appropriate.
- Preserve CSV structure, quoting, account names, dates, transaction grouping and balanced entries; fix exact-ID deletion.
- Use scoped, user-authorized file access and verify export success before reporting it.
- Disable delete-on-export pending explicit review; keep manual deletion available with confirmation and reliable completion.
- Review merged manifest, backup/data exposure, permissions, dependencies and release logging. Avoid unnecessary network access and platform-specific dependencies.

### 4. Validate and release
- Run static analysis, unit/widget regression tests and release build.
- Exercise Android 17 on an emulator or device, including modern storage, edge-to-edge layouts, navigation, lifecycle and relevant platform behavior changes.
- Verify exported CSV by importing it into a disposable GnuCash Desktop book.
- Document build commands, exact versions, test evidence, residual risks and deferred Apple validation.

## Acceptance criteria

- [ ] Supported, pinned toolchain builds an installable Android release APK targeting API 37.
- [x] Flutter analysis and automated tests pass, or any non-blocking residual warnings are explicitly documented and reviewed. (Four tests passed; 12 informational UI-library deprecations documented in BUILD.md.)
- [ ] Fresh installation starts without crashing; account-tree CSV import works, including cancellation and malformed input handling.
- [ ] Existing transaction entry, favorites and account navigation remain functional.
- [ ] Transactions persist across app restart; failed writes do not produce false success or silently discard data.
- [ ] Deleting a transaction removes only its intended entries and leaves valid CSV.
- [ ] Export works through Android-supported file access; canceled/failed export retains transactions; automatic deletion is disabled pending review.
- [ ] Exported transactions import successfully into GnuCash Desktop with correct accounts, dates, descriptions, amounts and balanced entries.
- [ ] Existing data formats remain readable, or any necessary migration is tested and documented with recovery provisions.
- [ ] Dependencies and Android configuration receive a security review; material findings are resolved or explicitly accepted.
- [ ] Android 17 runtime tests pass; release signing and installation instructions are documented without exposing secrets.
- [ ] Shared code and dependencies remain compatible by design with iOS/iPadOS; any unavoidable platform divergence is isolated and documented.
- [x] Apple build/runtime validation is explicitly marked deferred until macOS/Xcode testing is available.

## Change control

Work on maintenance/android-17; keep main unchanged until review. Use small, reviewable commits separating build migration, correctness/security fixes and tests where practical. Record reasons for dependency upgrades and behavioral changes. Any material scope expansion, data format change, package identity change, licensing change or avoidable Apple compatibility regression requires explicit review.

Do not claim Android 17 stability, security certification or Apple compatibility solely from static inspection or a successful build. Record actual validation evidence and outstanding limitations in the eventual pull request.
