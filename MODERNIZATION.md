# GnuCash Mobile — Modernization Plan

Status: Static audit completed ([AUDIT.md](AUDIT.md)); toolchain/source migration compiled and analyzed with tests passing ([BUILD.md](BUILD.md)); financial data integrity work is in progress; signing, security and runtime validation remain pending.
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

## Implementation Roadmap

The four implementation phases above describe the overall modernization approach. The workstreams below are the authoritative task-level tracker for this initiative on `maintenance/android-17`. Update checkboxes and the current workstream after each focused implementation increment, citing the relevant commit, test, build or runtime evidence. Partial implementation does not close a task; mark a task complete only when its stated completion conditions are supported by evidence. Release acceptance criteria below remain independent gates.

**Current workstream: 4. Financial data integrity (in progress).** Local development and runtime smoke testing may proceed in parallel using synthetic data only. Do not install over an existing financial-data-bearing installation or use real financial records while release blockers remain.

| Workstream | Status | Evidence / next step |
| --- | --- | --- |
| 1. Project governance | Complete | AGENTS.md and this initiative's scope and acceptance criteria |
| 2. Comprehensive static audit | Complete | [AUDIT.md](AUDIT.md); static findings, not runtime or full security certification |
| 3. Toolchain and build compatibility | Complete (build baseline) | [BUILD.md](BUILD.md); CI analysis, tests and debug/unsigned release builds passed |
| 4. Financial data integrity | In progress | Initial transaction sign and storage/deletion changes; validation pending |
| 5. Platform compatibility and security | Pending; prerequisite changes implemented | Runtime document access, platform configuration and security review |
| 6. Validation and stabilization | Pending; initial CI validation passed | Final regression, Android 17 runtime, signing and release gates |

### 1. Project governance

- [x] Establish product purpose, architectural boundaries and Android-first, cross-platform engineering principles in AGENTS.md.
- [x] Define the Android 17 stabilization objective, scope, governing decisions and release acceptance criteria.
- [x] Establish `maintenance/android-17` as the initiative branch, with main unchanged pending review.
- [x] Establish financial-data safeguards, synthetic-fixture policy and change-control rules.

### 2. Comprehensive static audit

- [x] Inventory source, tests, native platform projects, build configuration, dependencies and existing data contracts.
- [x] Identify and prioritize build blockers, financial correctness and persistence defects, dependency advisories and platform/security concerns.
- [x] Document source evidence, remediation options, regression scenarios and review decisions in [AUDIT.md](AUDIT.md).

The audit is complete for its recorded snapshot. Its findings remain open until independently remediated and validated; the full resolved dependency/native security review belongs to workstream 5.

### 3. Toolchain and build compatibility

- [x] Migrate shared Dart source to sound null safety and replace removed Flutter APIs while retaining existing workflows.
- [x] Pin a compatible stable Flutter/Dart baseline and resolved dependency versions; commit the solver-generated lockfile and enforce it in CI.
- [x] Modernize Android embedding, declarative Gradle integration and supported AGP, Gradle, Kotlin and JDK configuration; restore the verified Gradle wrapper.
- [x] Configure Android compile SDK 37.0, target SDK 37 and minimum SDK 24; retain application identity.
- [x] Preserve iOS/iPadOS projects and bundle identity; align the Apple deployment floor to iOS 15.0 for the selected toolchain. Apple build/runtime validation remains deferred.
- [x] Document exact tested toolchain, commands, dependency changes and limitations in [BUILD.md](BUILD.md).
- [x] Establish a successful CI baseline: dependency resolution, formatting, analysis (zero warnings/errors; documented informational deprecations), four synthetic tests, debug APK and unsigned release APK compilation.

Evidence: [BUILD.md](BUILD.md), including GitHub Actions run 51985700744 and the subsequent committed resolver lockfile/formatter output. Build compatibility is complete as a baseline, not evidence of release readiness, signing, installability or Android 17 runtime stability. Remaining platform and final-build checks are covered by workstreams 5 and 6.

### 4. Financial data integrity — IN PROGRESS

Prioritize the P0 persistence, deletion, account import and debit/credit correctness blockers in AUDIT.md (A01–A03, A05), together with related read/mutation behavior (A11–A12). The intent is to keep existing on-disk paths, CSV schema, transaction grouping and preference keys unless a material change is explicitly approved.

Completed foundations (recorded in BUILD.md; not closure of the broader audit findings):

- [x] Await account and transaction save writes and add basic account-import parsing and missing-file/cancellation/stale-favorite guards.
- [x] Disable automatic deletion on export; export is not confirmation of successful desktop import.

**Local smoke test and first integrity increment (2026-12-27).** The owner reported successful Android emulator launch, account-tree import, transaction export and GnuCash Desktop CSV import. An expense correctly selected as the mobile Debit Account appeared as a credit-card payment; this reproduces A03. It is not a financial correctness pass. The first source increment corrects signs for new entries, defaults an expense account context to the debit side, adds secure random transaction IDs and rejects duplicate/unbalanced new pairs. It serializes transaction reads and writes, validates stored row shape and finite amounts, replaces the transaction file through a flushed same-filesystem temporary file, removes exact transaction IDs without parsing physical lines, and waits for manual transaction deletion before showing success. Existing row fields and signs are retained; no legacy record correction is attempted. Synthetic regression tests cover signs, concurrent saves, exact-ID/quoted multiline deletion, malformed-storage rejection, reopening and clearing data. CI and Android/Desktop retesting of this increment are pending; account import validation, account persistence/recovery, full amount precision/locale validation, account deletion safety, and the remaining audit findings are still open.

**Follow-up runtime evidence (2026-12-27).** The first increment's CI run [52176614877](https://github.com/stevekirsch/gnucash-mobile/actions/runs/52176614877) passed analysis, all eight tests, debug and unsigned release APK compilation, and target/package identity inspection; the formatting gate failed in two files. The owner subsequently confirmed the corrected transaction signs, and reported that credit-card/liability totals in the mobile Accounts list were negative unlike GnuCash Desktop. The display fix follows GnuCash’s default Credit Accounts preference: reverse the signed aggregate for CREDIT, PAYABLE, LIABILITY, EQUITY and INCOME types only. Do not use absolute values or change stored/exported signs. Debit-normal amounts are unchanged, and positive raw debit balances in credit accounts (e.g., overpayments) display negative. New synthetic tests cover these sign conventions. CI and owner runtime confirmation of this follow-up change remain pending; no release acceptance criteria are closed.

Remaining implementation and focused regression tasks:

- [ ] Make account and transaction persistence recovery-safe (atomic replacement or equivalent); serialize conflicting writes and prevent overlapping saves/deletes from producing partial or lost records. (A01, A05, A11, A15)
- [ ] Distinguish missing/empty storage from corrupt/unreadable data, propagate errors, keep memory and disk state coherent, and report success only after durable completion. Preserve prior data on failure. (A01, A05, A11)
- [ ] Delete by exact transaction ID using CSV-aware parsing and serialization, preserving all unrelated split rows and valid CSV, including quoted/multiline fields. (A02)
- [ ] Make explicit manual account/transaction deletion awaited, confirmed and safe for pending records; prevent inadvertent orphaning or data loss. (A12)
- [ ] Validate full account-tree imports before replacement: expected schema, required fields, duplicate/missing hierarchy entries, valid encoding and bounded input size; handle cancellation and malformed files without replacing good data. (A05–A06, A17)
- [ ] Resolve favorites and account choices by valid full account identity; handle stale preferences and missing accounts; correct descendant-boundary aggregation and mobile totals. (A07, A13)
- [ ] Verify debit/credit amount sign mapping using a synthetic expense and transfer in a disposable GnuCash Desktop book; correct new-transaction mapping if the defect is reproduced. Never silently reinterpret or reverse preexisting records. (A03)
- [ ] Validate amounts, supported precision, dates, distinct eligible accounts and balanced splits; preserve decimal accuracy and canonical CSV representation without expanding accounting features. (A08–A09)
- [ ] Use collision-resistant persistent transaction identifiers and stable UI identity; preserve prior IDs and validate repeated identical purchases and grouping. (A10)
- [ ] Count and export a coherent snapshot by parsed transaction IDs, not physical lines; preserve exact fields, quotation, newlines and grouping. Ensure export success/failure is explicit, with all staged records retained. (A04, A14)
- [ ] Add focused synthetic regression tests for failure/recovery, concurrent or repeated actions, clean and corrupt storage, exact-ID deletion, existing-format reads, account imports/favorites, amounts/signs and balanced CSV grouping. (A01–A15, A17, A19)
- [ ] Exercise the corrected workflows with representative synthetic data, verify GnuCash Desktop CSV import (accounts, dates, texts, grouping, amounts, debit/credit and balance), and record actual results. Do not mark financial integrity complete merely because the build or automated tests pass.

### 5. Platform compatibility and security

Prerequisite changes already completed during the build migration:

- [x] Replace the obsolete path-based picker integration with a maintained user-authorized byte-based document import/save API in shared Flutter code.
- [x] Move the legacy directly pinned dependencies to compatible resolved versions, including the file_picker and archive advisory remediation documented in BUILD.md. Full advisory closure and native graph scanning are still pending.

Remaining implementation and review:

- [ ] Verify Android document-provider import/export (including local and cloud providers, cancellation, denied/failed writes, filename conflicts and correct output bytes); avoid broad storage or unnecessary network permissions. (A04, A17)
- [ ] Review lifecycle, mounting, asynchronous navigation, duplicate-tap/loading safeguards, edge-to-edge, keyboard, splash and platform UI compatibility; fix material defects without redesign. (A15, A18, B05–B06)
- [ ] Review merged release manifest, permissions, release dependency graph and actual APK; verify native/ZIP/ELF 16 KB page alignment. Review Jetifier and temporary Kotlin/AGP DSL compatibility flags and retain only justified flags. (B06–B07, D06)
- [ ] Scan resolved Dart runtime/dev and Android native dependencies, document actual findings and remediation or explicit risk acceptance. Preserve Apple compatibility; defer native Apple dependency resolution/scanning to macOS where required. (D01–D06, B08)
- [ ] Remove sensitive financial-record logging and sanitize user-visible and diagnostic errors. Review export privacy and privacy statement against actual behavior. (A16)
- [ ] Review and obtain owner approval for backup/data-exposure/recovery policy; implement approved safeguards without introducing silent data loss or unapproved cloud transfer.
- [ ] Document remaining cross-platform debt, native validation to perform on macOS/Xcode, and any owner decisions required before release. Do not claim Apple build/runtime validation has passed.

### 6. Validation and stabilization

- [x] Establish the initial CI compilation and automated-test baseline (workstream 3; four synthetic tests and debug/unsigned release builds).
- [x] Document local Windows validation instructions and explicitly defer macOS/Xcode/iOS/iPadOS build/runtime validation in BUILD.md.
- [ ] Run final formatting, enforced-lockfile resolution, static analysis and expanded synthetic regression tests against the corrected source.
- [ ] Build the final Android debug and release APKs; verify package identity, target API 37, manifest, native alignment and release artifact integrity with recorded evidence.
- [ ] Install on an isolated Android 17 emulator/device using synthetic data; exercise all existing workflows, storage, restart, failed/canceled operations, navigation, dark/light theme, locale, rotation, keyboard and edge-to-edge behavior. Validate relevant regression matrix scenarios in AUDIT.md.
- [ ] Independently validate the final desktop CSV round trip and data-integrity regression results against a disposable GnuCash book.
- [ ] Verify existing-format compatibility and safe upgrade/recovery with an authorized test installation and matching signing identity; do not uninstall an existing financial-data-bearing app to circumvent a signature mismatch.
- [ ] Confirm owner-controlled release signing/identity and document signing and installation instructions; verify a separately signed release install without committing secrets or publishing.
- [ ] Document final test/build/runtime and security evidence, explicitly accepted residual risks, deferred Apple checks and review decisions; check off the release acceptance criteria only when supported by observed results.
- [ ] Prepare the reviewable Android 17 release candidate for owner review. Do not merge to main or publish a release without authorization.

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
