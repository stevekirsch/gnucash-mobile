# GnuCash Mobile — Codebase and dependency audit

**Date:** 2026-12-26  
**Status:** Static audit completed; build, dependency resolution, full vulnerability scanning and runtime validation pending.  
**Repository:** stevekirsch/gnucash-mobile  
**Branch:** maintenance/android-17  
**Audited revision:** [f49334750724348c948fba828f66d480da0394a6](https://github.com/stevekirsch/gnucash-mobile/tree/f49334750724348c948fba828f66d480da0394a6)  
**Governing documents:** [AGENTS.md](AGENTS.md), [MODERNIZATION.md](MODERNIZATION.md), [README.md](README.md).

## 1. Executive assessment

**Recommendation: rehabilitate the existing Flutter application, not rewrite it.** The shared source is small (11 Dart application files, approximately 1,650 lines), with a thin Android activity and iOS app delegate. No server, accounting engine, database framework, architecture replacement or UI redesign is required to achieve the agreed milestone.

The current revision is **not ready for real financial records or an Android 17 release**. The immediate blockers are an obsolete build environment, unsafe persistence/deletion, an amount-sign mismatch to verify and correct against GnuCash, and obsolete dependencies with published security advisories.

The proposed work maintains the existing account-tree import, two-entry transaction creation, favorites, local transaction history and CSV export. It preserves shared Dart logic and both native projects. The existing app is a two-sided transaction recorder; arbitrary multi-split editing, automatic synchronization and importing desktop balances are not existing capabilities and are not required here.

### Evidence and limitations

- Retrieved complete repository tree at the audited revision: 80 tracked files, of which 55 are non-PNG files. Retrieved all 55 textual/configuration files and matched their returned blob SHAs to the tree. PNG assets were inventoried, not opened or audited for artwork provenance.
- Read governing documents, all app and test Dart files, dependency manifests/lockfiles, Gradle and native manifests, Android Kotlin entry point, relevant resources, iOS Podfile/lockfile, Xcode project, plist, Swift entry point and repository privacy/license/ignore files.
- Reviewed the official Flutter, Dart, Android and GnuCash guidance and package publisher documentation/advisory records listed below. Compared the original hosted-package inventory to the visible OSV Pub ecosystem listing and separately checked the file-picker advisory. This is a point-in-time advisory screening, **not** a machine-executed SCA scan or comprehensive native artifact security certification.
- Verified branch head before audit. The Linux scratch environment is not the Windows clone. Tool checks: OpenJDK 21.0.13.1 available; Flutter, Dart, adb, sdkmanager, Gradle, GnuCash, Xcode and osv-scanner unavailable on PATH; ANDROID_HOME and ANDROID_SDK_ROOT unset. No build, dependency resolver, analyzer, actual device/emulator, native dependency scan or desktop CSV import has been executed. Do not infer test results from static findings.
- Priorities below: **P0** = release blocker, **P1** = must address or explicitly review before release, **P2** = bounded technical debt/validation item. They express project impact, not CVSS severity. “Observed” means supported by source; runtime impact still needs regression reproduction.

## 2. Current architecture and data contract

| Layer | Implementation | Keep / change |
| --- | --- | --- |
| UI | Material widgets, Provider/ChangeNotifier, accounts drawer/tree, transaction form and favorites, export screen | Keep existing structure; migrate removed APIs, layout and lifecycle issues only |
| Accounts | lib/providers/accounts.dart: Account model and AccountsModel; hierarchical full names derived from CSV | Keep public account-tree format; validate before saving and build stable hierarchy |
| Transactions | lib/providers/transactions.dart: one CSV row per split; two rows generated per transaction; grouping via transaction ID | Keep compatible format; make persistence reliable and validate numeric/account semantics |
| Data storage | getApplicationSupportDirectory(): accounts.csv and transactions.csv; latter headerless. Favorites in SharedPreferences JSON | Keep file names, existing records and preference keys unless migration becomes necessary |
| Storage interchange | file_picker for imports; Android directory path + direct File write for exports; iOS application Documents export | Replace fragile external path assumption with user-authorized document I/O; cross-platform interface |
| Native Android | One FlutterActivity; no custom native business logic | Modernize host build and manifest |
| Native Apple | Swift FlutterAppDelegate + generated plugin registration; Podfile and Xcode project | Preserve bundle identity, device family, share workflow and shared code; defer runtime testing |
| Tests | One active account JSON test; commented-out widget smoke test | Add focused fixtures and real regression tests |

Current transaction CSV header in readTransactionsCsv:
`Date,Transaction ID,Number,Description,Notes,Commodity/Currency,Void Reason,Action,Memo,Full Account Name,Account Name,Amount With Sym.,Amount Num,Reconcile,Reconcile Date,Rate/Price`

The original transaction file has no header and contains two split rows sharing an ID. Do not silently rewrite old records or reinterpret the signs of existing stored amounts. Verify GnuCash's current multi-split import preset and map columns explicitly using a disposable book. GnuCash permits transaction-level fields on the initial row with subsequent split rows; preserve that behavior rather than arbitrarily repeating or changing fields. [GnuCash import manual](https://lists.gnucash.org/docs/C/gnucash-manual/trans-import.html) and [export manual](https://lists.gnucash.org/docs/C/gnucash-manual/trans-export.html).

## 3. Build and platform audit

### Existing and candidate toolchain

| Component | Original | Candidate / requirement (not yet tested) |
| --- | --- | --- |
| Flutter | .metadata stable revision 1aafb3a8b9b0c36241c5f5b34ee914770f015818; lockfile Flutter >=2.5.0 | Stable Flutter 3.50 latest available patch, pinned to actual version/revision at implementation |
| Dart | pubspec >=2.7.0 <3.0.0; lock >=2.14.0 <3.0.0 | Bundled Dart 3.14 in Flutter 3.50; sound null safety |
| Android compile/target/min SDK | 29 / 32 / 16 | 37 / 37 / 24 minimum supported by Flutter 3.50; confirm plugin requirements |
| AGP | 4.0.0 | 9.3.1 template baseline; Flutter 3.50 requires >=9.1.1 and <10 |
| Gradle | 6.1.1 | 9.5.0 template baseline; minimum 9.3.1 |
| Kotlin | 1.3.50 and kotlin-stdlib-jdk7 | AGP built-in Kotlin preferred if all plugins support it; otherwise supported KGP 2.4.20 template baseline (minimum 2.4.10 when applied) |
| JDK | Not pinned | 17 or compatible supported newer JDK; use one documented version consistently |
| SDK tools | Legacy implicit | Install platform 37 and appropriate stable build tools/SDK components; use SDK-manager and generated template guidance |
| iOS deployment | 9.0 | Flutter 3.50 documented floor iOS 15; synchronize Podfile, project and framework metadata as required, do not raise beyond actual support |
| Apple Xcode/CocoaPods | Old project; lock created with CocoaPods 1.10.0 | Record supported versions when Mac available; preserve existing project; no speculative SwiftPM migration |

Flutter 3.50 / Dart 3.14 are a documented stable release and Flutter currently lists API 24–37 and iOS 15–27 as supported. The candidate AGP/Gradle/Kotlin pairing follows the Flutter 3.50 template rather than choosing the newest unrelated tool version. Confirm patch version and compatibility by generating a temporary sibling sample project with that Flutter SDK and comparing the precise host scaffolding. Do not regenerate over the existing repository or copy over its identities/assets/configuration blindly. Use Android 17 final platform 37, not an SDK preview codename if final is available. Do not suppress Flutter dependency validation.

| ID / priority | Evidence and finding | Minimum remediation |
| --- | --- | --- |
| B01 / P0 | pubspec.yaml SDK bound excludes Dart 3, and shared Dart code relies on implicit nullable fields, parameters and returns. | Migrate all files/tests to sound null safety; model absence deliberately; use typed snapshots, callbacks and numeric conversions. A manual migration is reasonable for the small codebase; if using the historical migration tool, it requires Dart 2.19 and should be confined to a temporary environment. |
| B02 / P0 | android/settings.gradle, android/app/build.gradle and android/build.gradle use imperative Flutter scripts, JCenter, AGP 4, Kotlin 1.3, legacy lint/build DSL and compile SDK 29 below target 32. | Migrate to declarative Flutter plugin DSL, compatible AGP/Gradle/JDK and namespace; Google/Maven Central/plugin portal. Prefer Groovy if minimal diff or current template conventions if simpler. Review AGP 9 built-in Kotlin/new DSL with plugins; use documented temporary legacy flags only if necessary, with follow-up debt. |
| B03 / P0 | AndroidManifest.xml references removed io.flutter.app.FlutterApplication and legacy splash metadata; MainActivity.kt already extends embedding-v2 FlutterActivity. | Replace obsolete application class with current template placeholder/default; maintain v2 embedding, launcher activity export and existing icon/label/applicationId. Remove obsolete splash metadata where required. Set compile/target 37; do not change package identity. |
| B04 / P0 | android/.gitignore excludes gradlew, gradlew.bat and wrapper jar; repo contains only wrapper properties. No distribution checksum; release key.properties expected and local. | Restore reproducible official wrapper scripts/JAR with verified distribution checksum as appropriate; pin exact version; document local signing configuration and fail clearly if absent. Do not use debug key for production or commit keystores/passwords; extend ignore for *.jks/*.keystore as appropriate. |
| B05 / P1 | lib/constants.dart uses removed ThemeData backgroundColor/accentColor, AppBarTheme.textTheme and headline6. Material defaults have changed; Flutter 3.50 also formally deprecates bundled Material/Cupertino libraries. | Replace removed properties with supported equivalents (color scheme, titleTextStyle, etc.). Preserve colors and readable contrast. Distinguish actual removal from deprecation; defer standalone UI-library migration if bundled APIs still work and supported for this release, unless necessary. |
| B06 / P1 | android/gradle.properties enables Jetifier (old AndroidX bridge); old Android styles and launch background. | Remove Jetifier only if dependency graph proves unnecessary; check Android splash, dark theme, status/navbar, lifecycle, keyboard and edge-to-edge. No opt-out workaround on Android 16+. |
| B07 / P1 | Flutter packages contain native .so files even though this app has minimal Kotlin. | Verify final APK native libraries and ZIP/ELF alignment for 16 KB page support; test at least one 64-bit 16 KB device/image if available. Inspect merged manifest and APK, not just source XML. |
| B08 / P1 | ios/Podfile and Xcode project pin deployment 9.0; AppFrameworkInfo.plist has old minimum. Xcode target supports device families 1,2 and old signing team. | Preserve iPhone/iPad, existing bundle ID and orientation support. Align deployment floors only as required by chosen Flutter/plugins. Do not replace signing team or publish until authorized. Refresh pods or use supported integration on Mac; no Android-specific business logic. |

Relevant sources: [Flutter stable release notes](https://docs.flutter.dev/release/release-notes), [Flutter 3.50/Dart 3.14 announcement](https://docs.flutter.dev/release/whats-new), [supported platforms](https://docs.flutter.dev/reference/supported-platforms), [Flutter tool minimums](https://docs.flutter.dev/release/breaking-changes/android-build-tool-minimum-versions), [Android API/tool compatibility](https://developer.android.com/build/releases/about-agp), [SDK setup](https://developer.android.com/about/versions/17/setup-sdk), [Gradle plugin migration](https://docs.flutter.dev/release/breaking-changes/flutter-gradle-plugin-apply), [v1 embedding removal](https://docs.flutter.dev/release/breaking-changes/v1-android-embedding), [Dart 3 migration](https://dart.dev/resources/dart-3-migration), [edge-to-edge](https://docs.flutter.dev/release/breaking-changes/default-systemuimode-edge-to-edge), [16 KB pages](https://developer.android.com/guide/practices/page-sizes).

## 4. Dependency audit

Original lockfile: **57 entries**; 52 hosted packages (8 direct, 44 transitive) and 5 SDK entries. Seven hosted runtime direct dependencies, one hosted dev dependency; Flutter and flutter_localizations are SDK runtime dependencies; flutter_test is an SDK dev dependency. All original hosted entries use the legacy pub.dartlang.org URL; regenerate a modern lock with normal pub.dev resolution and hashes. No direct Git/path custom package sources are declared.

Versions in the next table are observed current publisher releases or candidates on the audit date, not approved pins. Resolve against the exact pinned Flutter release. Do not upgrade unrelated packages just to maximize versions.

| Direct dependency | Original resolved | Candidate / disposition | Rationale and cross-platform effect |
| --- | --- | --- | --- |
| csv | 5.0.0 | Try compatible patched 5.x/6.x first; 9.0.0 current, newer majors redesigned API | Retain CSV semantics and familiar converters if supported and secure; if migrating major API, isolate codec and lock delimiter, quoting, newlines and string typing with tests. Pure Dart. |
| cupertino_icons | 1.0.3 | Retain compatible release or remove if verified unused; current 2.0.0 | No explicit CupertinoIcons use in app source. No need to bump major blindly. Asset-only, Android/iOS compatible. |
| file_picker | 4.1.6 | **Upgrade required. Prefer 13.6.3 candidate** | CVE below, AGP 9 compatibility and modern picker/save API. 12+ redesigned picker API; shared byte-based pick/save is appropriate. iOS/Darwin support; current min iOS 14 below Flutter's floor. 13.6.3 addresses recent Android overwrite/save defect via android_file_picker 2.4.1. Verify actual package source, resolved Android and Darwin versions, cancellation and app-local/cloud-provider behavior. |
| intl | 0.17.0 | Match flutter_localizations exact SDK pin; 0.20.3 recent stable public package | Old ^0.17 constraint cannot accommodate modern pin. Use locale for display only; use explicit canonical CSV numbers/dates. Pure Dart. |
| path_provider | 2.0.5 | 2.1.7 candidate | Maintained Android/iOS plugin; app internal directory API retained. Verify directory continuity for upgrade and native toolchain compatibility. |
| provider | 6.0.1 | 6.1.6 candidate (compatible 6.x) | Keep ChangeNotifier/provider architecture; no need to replace state management. Pure Flutter. |
| shared_preferences | 2.0.8 | 2.5.6 candidate | Maintained Android/iOS implementation; update resolved platform plugin; retain old preference keys/legacy API initially if needed for compatibility. Noncritical favorites only, not transaction storage. |
| flutter_launcher_icons (dev) | 0.9.2 | Remove dev dependency/config only if no regeneration workflow is needed, or update to 0.14.4+ compatible and modern config | Icons are already checked in. Old dev graph includes archive/image. Preserve icon assets and copyright/license notices; no rebranding. |
| flutter, flutter_localizations, flutter_test | SDK 0.0.0 placeholders | Match pinned Flutter SDK | Do not treat SDK placeholders as actual package release numbers. |

Publisher references: [csv](https://pub.dev/packages/csv/versions), [cupertino_icons](https://pub.dev/packages/cupertino_icons), [file_picker versions](https://pub.dev/packages/file_picker/versions), [file_picker changelog](https://pub.dev/packages/file_picker/changelog), [android_file_picker](https://pub.dev/packages/android_file_picker), [intl](https://pub.dev/packages/intl), [path_provider](https://pub.dev/packages/path_provider), [provider](https://pub.dev/packages/provider/changelog), [shared_preferences](https://pub.dev/packages/shared_preferences), [flutter_launcher_icons](https://pub.dev/packages/flutter_launcher_icons/versions).

### Advisory screening

| ID / priority | Published issue and original relevance | Required action |
| --- | --- | --- |
| D01 / P0 | [CVE-2026-38093 / GHSA-r2rg-pm28-j8gw](https://github.com/advisories/GHSA-r2rg-pm28-j8gw), unreviewed GHSA, reported path traversal in Android file_picker through 10.3.10. Locked 4.1.6 is in described range; picker handles account CSV from external providers. Exact exploitability of this older implementation not independently tested. Publisher documents correction in [11.0.2](https://pub.dev/packages/file_picker/changelog). | Upgrade beyond affected range to a supported fixed release. Verify modern Android implementation and external-provider input handling. |
| D02 / P1 | [GHSA-9v85-q87q-g4vg / CVE-2023-39139](https://osv.dev/vulnerability/GHSA-9v85-q87q-g4vg) and [GHSA-r285-q736-9v95](https://osv.dev/vulnerability/GHSA-r285-q736-9v95), high severity, archive versions through 3.3.7; 3.1.11 explicitly listed. Fixed in 3.3.8. The app source does not import archive directly; likely build/dev-tool/image dependency, not evidence of runtime exploitability. | Remove obsolete dev-only dependency if not needed or resolve patched archive via supported parent dependency. Verify actual dependency path and runtime reachability; no unsafe overrides. |
| D03 / P1 | [GHSA-3hpf-ff72-j67p](https://github.com/advisories/GHSA-3hpf-ff72-j67p), shared_preferences_android 2.3.3, patched 2.3.4. Not an exact match to the original lock: older shared_preferences 2.0.8 predates separately resolved Android plugin. | Ensure new Android platform implementation excludes affected version; verify migration of existing favorites. |
| D04 / P1 | [CVE-2026-27704](https://github.com/dart-lang/sdk/security/advisories/GHSA-q739-79rh-vmvp) affects old Dart/Flutter Pub package extraction tools; patched in Dart 3.11/Flutter 3.41. Official advisory notes audited pub.dev packages are not affected by that extraction scenario. | Use latest stable patched SDK and trusted registry; do not reuse old SDK for routine builds. |
| D05 / P1 | iOS Podfile.lock contains DKImagePickerController 4.3.2, DKPhotoGallery 0.0.17, SDWebImage 5.10.1 and SwiftyGif 5.3.0. No complete native advisory scan was available; old package chain is unnecessary for CSV. file_picker 12+ removes its old Darwin photo-gallery chain. | Regenerate resolved Apple graph on Mac, check actual remaining pods/SPM dependencies and advisories. Do not declare them clean or upgrade pods in isolation without testing. |
| D06 / P1 | Gradle/Maven native graph absent from source lock; obsolete wrapper and repositories. | Resolve and inventory Android release/runtime dependency graph after migration, scan with maintained advisory tooling, review plugins' manifests and licensing. Check full Pub graph (including SDK-pinned and dev packages), Android Maven and Apple CocoaPods/SwiftPM dependencies as applicable to actual resolved artifacts. |

Screening methodology: the 52 locked hosted package names were compared against the visible [OSV Pub ecosystem index](https://osv.dev/list?ecosystem=Pub), which listed 12 records at audit time. The direct named match was archive, with the two advisories above; shared_preferences_android is relevant prospectively but absent in this lock. Independently checked the unreviewed file-picker CVE. Absence in this index is not proof of safety; unreviewed or native advisories can be missing. At implementation, record `flutter pub get`, `flutter pub outdated`, `flutter pub deps --style=compact`, a machine-readable SCA result (OSV or equivalent for supported lockfiles), Maven dependency inventory and unresolved advisory disposition. Prefer upgrading vulnerable packages instead of suppressing reports. See [Dart advisory guidance](https://dart.dev/tools/pub/security-advisories). Track dev/build dependencies separately from shipped runtime code. Do not claim security certification.

### Transitive inventory (original lock)

- archive 3.1.11
- args 2.3.0
- async 2.8.2
- boolean_selector 2.1.0
- characters 1.2.0
- charcode 1.3.1
- clock 1.1.0
- collection 1.15.0
- crypto 3.0.1
- fake_async 1.2.0
- ffi 1.1.2
- file 6.1.2
- flutter_plugin_android_lifecycle 2.0.4
- flutter_web_plugins 0.0.0
- image 3.1.1
- js 0.6.3
- matcher 0.12.11
- meta 1.7.0
- nested 1.0.0
- path 1.8.0
- path_provider_linux 2.1.0
- path_provider_macos 2.0.2
- path_provider_platform_interface 2.0.1
- path_provider_windows 2.0.3
- petitparser 4.4.0
- platform 3.0.2
- plugin_platform_interface 2.0.2
- process 4.2.4
- shared_preferences_linux 2.0.2
- shared_preferences_macos 2.0.2
- shared_preferences_platform_interface 2.0.0
- shared_preferences_web 2.0.2
- shared_preferences_windows 2.0.2
- sky_engine 0.0.99
- source_span 1.8.1
- stack_trace 1.10.0
- stream_channel 2.1.0
- string_scanner 1.1.0
- term_glyph 1.2.0
- test_api 0.4.3
- typed_data 1.3.0
- vector_math 2.1.1
- win32 2.2.10
- xdg_directories 0.2.0
- xml 5.3.1
- yaml 3.1.0

Use the lockfile as the authoritative full inventory. Above includes SDK transitive entries flutter_web_plugins and sky_engine; they resolve with Flutter rather than pub.dev. No direct app dependency on web/Windows/Linux support is necessary; transitive platform implementations are not a reason to remove iOS support or add platform-specific workarounds.

## 5. Application correctness, security and reliability findings

Source paths and line numbers refer to audited commit; priorities are release-impact judgments.

| ID / priority | Source / observed issue | Required minimal fix and evidence |
| --- | --- | --- |
| A01 / P0 | lib/providers/transactions.dart:154–183 and lib/widgets/transaction_form.dart:243–256. Async void addAll does not await file.writeAsString; try/catch misses asynchronous I/O errors. Caller reports creation immediately; in-memory state can disagree with disk, and concurrent saves may interleave. | Return/await Future, serialize mutations, write both splits together with recovery-safe replacement/flush, publish state only after success; disable duplicate submit; error visibly. Test restart, failed write and rapid saves. |
| A02 / P0 | transactions.dart:199–231. remove uses substring matching on physical lines and writes lines.toString() instead of valid CSV. Quoted multiline rows are not physical lines. Unawaited rewrite, reread and unconditional UI success (transactions_view.dart:35–42) create corruption/race risk. | Parse logical CSV records, compare exact transaction ID; remove precisely its split rows, serialize valid CSV and atomically replace, await completion. Confirm swipe/deletion only when successful; ensure remaining rows survive with commas, quotes, multiline and overlapping IDs. |
| A03 / P0 | transaction_form.dart:71–77, 117–192. Positive amount assigned to UI-labeled Credit Account, negative to Debit Account. GnuCash's Amount import convention is positive debit, negative credit. Existing rows balance numerically but may invert intended accounts. | Confirm using standard GnuCash Export Format preset in disposable ledger with known expense/payment. Correct new transaction mapping if reproduced (do not reverse legacy records automatically), clearly preserve preexisting data. [GnuCash CSV Amount semantics](https://www.wiki.gnucash.org/wiki/CSV_Import_Amount). |
| A04 / P0 | export.dart:109–140. Directory selection is converted to pathname and used for direct external write; picker grants documented Storage Access Framework URIs, not unrestricted path permissions. Optional checkbox deletes all transactions after output creation; can delete later/unexported pending rows; file name includes only date + millisecond component, collision risk. | Use common document save with bytes via maintained plugin, unique timestamp/identifier and no accidental overwrite. Keep explicit user-selected destination and handle cancellation/failure. **Disable auto-delete as agreed.** Do not infer desktop import confirmation. |
| A05 / P0 | accounts.dart:228–252; main.dart:95–121; intro.dart:21–38. Missing file throws; FutureBuilder ignores error vs loading. Import saves raw bytes without parse validation, does not await write, notifies before durability; delete unawaited. | Distinguish no accounts, loading and I/O/corrupt-data errors. Validate entire imported account tree before replacement; retain previous data on error; await write/delete and refresh. One shared import implementation and typed picker handling. |
| A06 / P1 | accounts.dart:75–93,176–225. Assumes 12 non-null string columns, blindly discards header, relies on parent preceding child, permits duplicate full names and treats any non-placeholder account as valid. Field trim may alter names/notes; numeric parsing disabled (good). | Validate schema/headers and row length, BOM, quoting, accepted line endings and separator policy. Build hierarchy in two passes and reject ambiguous/missing parent/duplicate names or provide clear supported handling; check hidden/placeholder/commodity semantics without changing intended scope. Avoid lossy trimming of actual content. |
| A07 / P1 | accounts.dart:114–162,228–238, favorites.dart:42–72 and transaction_form.dart:147–188. JSON stores full Account and descendants; stale favorites refer to deleted/reimported accounts, firstWhere can throw. Account lookup searches roots only; state can retain stale lists after deletion. | Resolve favorites by exact valid full name, treat absent/corrupt/stale values safely, clear invalid selections and check preference return. Preserve existing preference keys/schema where possible; no new state library. Cache validated account state coherently. |
| A08 / P1 | transaction_form.dart:71–97, 197–223. Amount only tests nonempty; focus loss parses empty/invalid text, parse yields num not necessarily double; nonfinite/negative/zero input and date cancellation not handled. Date parser non-strict; amount formatted with locale currency. | Parse/validate finite supported amounts, enforce positive magnitude and supported currency precision; handle cancel and invalid dates using strict parsing. Validate selected accounts are distinct valid non-placeholder accounts. Bind locale for display; use canonical decimal and ISO date for export. No new multi-currency feature. |
| A09 / P1 | transactions.dart:21–48,56–73, transaction_form.dart:71–77. Binary floating-point for money; amounts may be malformed/null, currency unset despite account attributes; balance folds use doubles. Transaction number and rate cast to int; text trimmed. | Preserve exact decimal value at CSV boundary, validate precision by supported commodity and avoid silent rounding/loss. Prefer decimal-string or exact minor-unit internal representation where narrowly justified (evaluate if simple supported currency limits suffice); retain on-disk CSV columns/read existing values. Test decimals, signed pair, locale and large/invalid amounts. Do not implement foreign-exchange ledger. |
| A10 / P1 | transaction_form.dart:250–253 uses UniqueKey().toString() as persistent ID: widget diagnostic identity is not a durable collision-resistant transaction identifier. transactions_view.dart:34 builds dismissal keys from nonunique description/account. | Generate durable unique transaction IDs (e.g., UUID or secure random ID, with collision check), keep old IDs unchanged; use stable split/transaction identity in widgets. Test identical repeated purchases and restart. |
| A11 / P1 | transactions.dart:89–151 catches read exceptions and returns null, treating missing, corrupt and inaccessible file similarly; all records and index are recreated during reads, could leave stale state on error. | Missing/empty file is legitimate zero records, corruption/error is explicit and never authorizes destructive operations. Validate parsed split IDs/amount/account columns. Load and update state coherently; retain malformed original bytes for recovery. |
| A12 / P1 | main.dart:151–193 deletes accounts separately from transaction data; no-transactions branch does not return; both confirmations report success before completion. Account removal can leave transactions orphaned or favorites stale. | Preserve explicit manual deletion with reliable confirmation, clear no-op behavior, warn/prevent account deletion if pending transactions would lose mappings, and distinguish success/failure. Do not silently delete unrelated data. |
| A13 / P1 | list_of_accounts.dart:38–47 aggregates using startsWith(fullName) without account separator boundary; a sibling with same prefix can be counted. transactions_view.dart:30–31 reparses locale-agnostic amount string with locale-aware number format. | Exact match or fullName + ':' descendant boundary; format numeric values directly. Label balances clearly as mobile-recorded totals, not desktop balances, if misleading; verify locale behavior. |
| A14 / P1 | export.dart:58–62 counts physical newline characters divided by two; multiline descriptions break count; snapshot may be stale while picker open. | Count transaction IDs from parsed records, export coherent snapshot with all required split data, do not remove any data. Test multiline and repeated exports. |
| A15 / P1 | Async navigation/pop/snackbar and callbacks in main.dart, intro.dart, export.dart, account_view.dart, list_of_accounts.dart and transaction_form.dart may use unmounted contexts; FutureBuilders create new futures during rebuild; repeated saves and picker operations can race. | Add mounted checks, sensible loading/disabled states and awaited error handling. Stabilize futures only where needed. Test back/cancel, rotation, app background/restart and rapid taps. |
| A16 / P1 | transactions_view.dart:45–46 logs full transaction via toString (includes account, description, memo, amount); providers log exceptions, and Account.toString exposes fields. | Remove financial/debug record dumps; sanitize error logging and ensure release output does not contain file contents, account paths or payee details. Use non-sensitive actionable UI errors. |
| A17 / P1 | Import uses unfiltered file picker and readAsString; entire file loaded into memory; no size/encoding validation. Malformed or oversized inputs could exhaust memory or poison app state, especially Android 17 memory limits. | Restrict to CSV/document picker where practical (do not rely solely on extension), validate encoding/header and bounded size, reject clear malformed inputs without changing prior files. Avoid new archive or arbitrary file handlers. |
| A18 / P2 | lib/main.dart supportedLocales builds Locale from numberFormatSymbols keys via underscore split; script/region combinations are simplified and actual localizations may differ. | Verify en_US plus another decimal/date locale; use supported locale metadata and avoid expansion to a translation project. |
| A19 / P2 | Legacy empty commented widget test, one JSON test with assert and print; no persistence, deletion, CSV, import/export or lifecycle regression suite. | Add focused behavior tests, use expect assertions and temporary/synthetic fixtures, avoid adding broad test infrastructure or committing personal data. Review original fixture provenance before retaining; do not reproduce account details in reports. |

Do not mark a finding closed because its proposed fix compiles. For financial correctness, verify actual stored and exported data. The suggested internal decimal representation is an implementation option, not an approved data format change.

## 6. Security/privacy surface and iOS/iPadOS preservation

- **Android permissions.** Main manifest has exported launcher (appropriate for launcher intent), no explicit runtime storage/network permission in main; debug and profile manifests declare INTERNET for development. Plugins can add permissions via manifest merger. Inspect release manifest and require no unnecessary network, media, all-files, or LAN permission. Android 17 local network permission changes do not justify adding a permission to an offline recorder. Use SAF user-mediated file selection/save; verify provider-based files, not just Downloads. [Storage Access Framework](https://developer.android.com/training/data-storage/shared/documents-files), [Android 17 all-app changes](https://developer.android.com/about/versions/17/behavior-changes-all), [target-37 changes](https://developer.android.com/about/versions/17/behavior-changes-17).
- **Local financial data and backup.** App stores CSV and favorite serialized account metadata in app-private locations; this is OS sandboxing, not app-level encryption. Main manifest does not specify backup policy or extraction rules. Android Auto Backup defaults on for targeted apps, may include files/preferences, and device transfer differs from cloud backup. Explicitly review cloud and device-transfer policy, avoid silent disclosure or unrecoverable loss, document recovery via user-exported copies. Recommend excluding financial CSV and favorite metadata from automatic cloud backup unless owner expressly chooses an appropriate encrypted policy; review device-to-device and iOS equivalents rather than blanket deleting backups or claiming allowBackup alone protects all transfers. [Android Auto Backup](https://developer.android.com/identity/data/autobackup). This policy choice needs review before implementing; do not add a proprietary encryption/key-management subsystem merely for modernization.
- **iOS/iPadOS.** Info.plist enables UIFileSharingEnabled and LSSupportsOpeningDocumentsInPlace; existing exported CSV in Documents is intentionally user-accessible; keep internal ledger staging in Application Support. Preserve device families 1 and 2 and supported orientations. Photo library description says access not needed; review/remove unnecessary permission configuration only if the chosen picker does not use it. Use the modern cross-platform pick/save API with appropriate UI on both platforms. Preserve the native bundle identifier; original signing team is not a credential but may require owner-controlled configuration on a Mac. Avoid Android-only storage adapters in business logic. Refresh any required deployment target/Podfile configuration and document deferred Mac validation; review Apple privacy manifests/required-reason APIs and recoverability/backup settings when building on Mac.
- **Export privacy.** User chooses location; exported CSV contains financial data in plaintext by design. Provide clear destination/success and never automatically upload to an arbitrary service. Clean plugin-managed temporary caches only after safe processing, and do not erase unrelated app temp files. Retain cancel/retry behavior.
- **Privacy statement.** PRIVACY.md is a 2021 generic policy asserting no personal data collected while mentioning usage data, trackers and logs. Source has no apparent analytics/cloud integration; user-supplied financial data is still processed locally. Review statement against actual platform backup and file behavior before release; do not promise no data leaves the device if users select cloud providers or backups.
- **Distribution.** MIT LICENSE is present; preserve original notice. Do not assume rights to third-party brand/artwork beyond existing repository license; review before public redistribution. No licensing, rebranding or Play/App Store publication in this milestone.

## 7. Execution sequence (next work)

1. **Build baseline:** On an SDK-equipped environment, capture exact Flutter/SDK/JDK versions and original failure output if safe/possible. Use a temporary current Flutter template for comparison. First compatibility commit migrates Android configuration, wrapper, package constraint, SDK-pinned dependencies, null safety and supported Flutter API calls. Maintain iOS project and compatible dependency floors. Keep no financial workflow behavioral change except necessary compilation and security-related dependency selection; dependent plugin APIs may require associated import/export changes in a separate focused commit. Resolve and commit modern lockfile, record chosen versions and reasons. Do not use test-only signing in a production build.
2. **Persistence and correctness:** Fix A01–A03 and A05/A11/A12 together where mutations share storage contract; keep paths and file formats. Add focused tests for exact-ID removal and write failure, old-format reads, invalid/duplicate account imports, stale favorites, positive debit/negative credit and correct CSV grouping. Keep changes reviewable, no convenience features. Resolve remaining correctness issues in small commits.
3. **Scoped import/export and security:** Implement shared picker byte-based import/save, disable automatic deletion, handle canceled/failed export and overlapping operations; resolve advisories; inspect manifest, backup policy (owner review), logs, permission surface, amount/date handling and release graph. Review platform dependencies.
4. **Validation:** Analyze, execute regression suite, build APK, verify package identity and API target, check 16 KB alignment, install and exercise Android 17; test desktop import into disposable GnuCash book with synthetic samples. Apple build/runtime explicitly deferred; keep source/platform configuration intact. Record evidence in report/PR and check acceptance criteria in MODERNIZATION.md only after observed pass.

### Minimum regression matrix

| Scenario | Expected result |
| --- | --- |
| Clean install without files | Normal import entry screen, no crash or obscured storage failure |
| Valid tree; root/subaccount; file has CRLF/LF, BOM, quoted comma or newline, numeric-looking account name | Exact names and correct tree, only eligible accounts selectable |
| Malformed/truncated/duplicate or unsupported CSV, canceled picker, unreadable file | Clear failure or no-op, old account data untouched |
| Stale favorites and removed account; account with matching name prefix | No crash, valid eligible choices, correct hierarchy and mobile totals |
| Expense 12.34: debit expense, credit checking; transfer; repeated identical purchase | Expected positive/negative amounts, two balanced rows per unique ID; distinct transaction IDs |
| Empty/invalid/nonfinite/over-precision amount; canceled date; date/currency locale variation | No crash, no invalid saved transaction; canonical CSV stable |
| Failed write, duplicate taps, process restart, app killed during mutation | No false success or half transaction, persisted valid old or complete new state, error/recovery visible |
| Delete one transaction from multiple with similar IDs, quoted text and multiline rows | Only intended ID removed, valid CSV and both split rows retained for remaining IDs; persistence across restart |
| Manual delete canceled or failed; deleting accounts with unexported transactions | No unintended data loss; explicit confirmation and error |
| Save CSV via local and cloud document providers, name conflict and canceled/denied/failed save | Correct destination bytes on successful save; no overwrite without appropriate user choice; all transactions retained |
| GnuCash desktop round trip | Import with documented preset; compare exact full account, description, note, amount, date, grouping and debit/credit, no imbalance account |
| Android 17 portrait/landscape, nav modes, dark/light theme, keyboard, rotation and back | No clipping, unsafe inset overlap, crash or unexpected duplicate action |
| Upgrade existing installation (matching signing key) | Files and favorite keys remain usable; note inability to replace original store-signed install with different key; test migration on own signed builds |
| Apple future | macOS/Xcode resolution/build, iPhone and iPad layouts, Files app/picker and save, reopen persisted data; deferred, not passed |

### Commands to run when tooling is available (not executed here)

From repository root on Windows after synchronizing maintenance branch:

```powershell
git status --short --branch
flutter --version
dart --version
flutter doctor -v
java -version
flutter pub get
flutter pub outdated
flutter pub deps --style=compact
flutter analyze
flutter test
flutter build apk --release
adb devices
adb shell getprop ro.build.version.sdk
adb shell getconf PAGE_SIZE
```

Also run Android wrapper `gradlew.bat -version`, `gradlew.bat :app:dependencies --configuration releaseRuntimeClasspath` from android/, inspect merged manifest and APK target SDK via Android SDK tooling and verify signing/ABI/page alignment using official build tools. For dependency security, execute a supported OSV/SCA scanner against resolved lockfiles and native graph after toolchain setup; record scanner version, date, commands/results and remaining findings. Install release APK on authorized test device/emulator with synthetic data; do not uninstall an existing financial-data-bearing app to work around a signing mismatch. On Mac later, run appropriate pod resolution, iOS build for simulator and iPad tests. Never commit local.properties, signing secrets, APKs with private data or real account/transaction exports.

## 8. Milestone status and review decisions

**Static audit: complete for the audited snapshot.** No application code or dependency pins changed in this document. No acceptance criteria in MODERNIZATION.md have been marked complete. Full dependency resolution/scanning, build, regression and Android 17 runtime verification are mandatory subsequent gates.

Review items before release:
- Confirm necessary Android minimum SDK increase to documented supported floor 24 and Apple deployment alignment to iOS 15.
- Confirm actual CSV Amount mapping with desktop before changing new-entry sign logic; retain legacy transactions unmodified.
- Agree on backup/recovery policy for sensitive account/transaction staging data. Do not silently introduce data-loss risk or automated cloud transfer.
- Confirm app identity/signing plan if installed alongside existing official app or for publication. Keep current identity during modernization unless explicitly directed otherwise.
- Confirm no need for feature expansion; adding arbitrary splits, import/sync redesign, backup service, encrypted database, app-level authentication or UI framework replacement is deferred unless evidence shows a release-blocking requirement.

Proceed with compatibility migration on maintenance/android-17 only. Re-evaluate version candidates using actual resolver/build evidence and review cross-platform effects before locking them.
