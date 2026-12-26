# Android 17 build migration

Status (2026-12-26): **candidate source migration; not build-validated**. See
[MODERNIZATION.md](MODERNIZATION.md) and [AUDIT.md](AUDIT.md). Do not install
this branch over an existing financial-data-bearing installation or use it
with real financial data. The persistence/deletion and desktop CSV mapping
release blockers in the audit are not all resolved.

## Candidate toolchain

| Component | Version / policy |
| --- | --- |
| Flutter | 3.50.0 stable (framework revision ab2912035e160d9cad6306df307576da6128ebdb) |
| Dart | 3.14 bundled with Flutter |
| Android SDK | compile and target API 37; minimum API 24 (Flutter supported floor) |
| AGP | 9.3.1 |
| Gradle | 9.5.0, binary distribution |
| Kotlin Gradle Plugin | 2.4.20; temporary Flutter 3.50 template legacy compatibility flags |
| Java | JDK 17 or supported newer; use one consistent install (local inspection has 21.0.13.1) |
| Apple deployment target | iOS 15.0; iPhone and iPad remain targeted, runtime testing deferred |

Explicit API 37 matters: the default compile and target SDK in Flutter 3.50
are 36. Kotlin built-in and AGP's new DSL should be enabled only after the
resolved plugin graph passes compatibility checks; the current two flags
match the Flutter 3.50 generated template. No Flutter validation bypass,
dependency override, JCenter or Android-only Dart business logic is used.

The official Gradle 9.5.0 wrapper scripts and JAR have been restored from
[Gradle v9.5.0](https://github.com/gradle/gradle/tree/v9.5.0). The wrapper JAR
SHA-256 was checked against the
[official checksums](https://gradle.org/release-checksums/):
`497c8c2a7e5031f6aa847f88104aa80a93532ec32ee17bdb8d1d2f67a194a9c7`.
The distribution checksum is pinned in gradle-wrapper.properties.

Sources: [Flutter 3.50 release](https://flutter.dev/blog/whats-new-in-flutter-3-50),
[Android build tool requirements](https://docs.flutter.dev/release/breaking-changes/android-build-tool-minimum-versions),
[Flutter supported platforms](https://docs.flutter.dev/reference/supported-platforms),
[AGP built-in Kotlin migration](https://docs.flutter.dev/release/breaking-changes/migrate-to-built-in-kotlin/for-app-developers).

## Dependency and source changes

Exact direct package versions are candidate constraints, not a solved
dependency graph. Keep the previously committed pubspec.lock as the
historical resolver seed until Flutter resolves the new manifest; **it does
not describe the migrated app**. Do not hand-edit hashes, declare security
findings resolved, or build with `--no-pub` before resolving. Commit the
actual solver-produced lockfile once validated. Apple Podfile.lock similarly
requires resolution on macOS; do not manually fabricate a native lockfile.

CSV 6.0.0 retains the old converters. Intl 0.20.3 matches the Flutter 3.50.0
localizations package. Updated file_picker 13.6.3 is outside the reported
vulnerable range and replaces the obsolete result/path APIs; verify exact
resolved Android and Darwin versions. The shared Dart picker takes bytes
from a selected CSV and saves exported bytes through a user-authorized
document picker on Android and Apple. No automatic deletion accompanies
export. Existing application-support file paths and CSV column ordering
remain unchanged. The legacy SharedPreferences API and keys are retained.
The launcher-icon generation workflow is kept, with a current dev package;
existing shipped icons are unchanged. Verify archive and other build-time
transitives using the resolved graph.

Sound null safety explicitly represents optional fields, snapshots and
picker cancellation. Minimal guards handle missing account files, stale
favorite choices and canceled dates. Basic parsing precedes account import;
account and transaction saves are awaited. Complete atomic write/recovery,
exact-ID deletion, rigorous CSV validation, debit/credit verification,
amount accuracy and concurrency remain the financial-integrity milestone.
The included tests use synthetic account and transaction data.

## Local Windows validation

Install the exact stable Flutter SDK from the
[official archive](https://docs.flutter.dev/install/archive), a compatible
JDK (Java 17+), Android Studio/command-line tools, Android SDK platform
37, suitable build tools and emulator/system image. Ensure Flutter is on
PATH and set JAVA_HOME consistently. Accept Android SDK licenses via
`flutter doctor --android-licenses`. Do not override Flutter checks.

From the repository root on the maintenance branch:

```powershell
git status --short --branch
flutter --version
dart --version
java -version
flutter doctor -v
flutter pub get
flutter pub outdated
flutter pub deps --style=compact
flutter analyze
flutter test
flutter build apk --debug
flutter build apk --release
```

Use `dart format lib test` after SDK installation and review its diff.
Check the new pubspec.lock before building without dependency resolution.
Check the release runtime graph via
`cd android; .\gradlew.bat :app:dependencies --configuration releaseRuntimeClasspath`.
Scan resolved dependencies and inspect release merged manifest and APK,
including target API 37 and 16 KB alignment. Test only with synthetic
data on a separate emulator/device. Real signing is optional for local
compilation: release remains unsigned without android/key.properties.
A separately signed release is required for installation/distribution.
Never use debug signing as a production release, disclose a keystore, or
uninstall an existing app with user data to work around signature mismatch.

For actual release signing, set the owner-controlled local
android/key.properties values keyAlias, keyPassword, storeFile and
storePassword. Keep this file and the keystore untracked. Application ID
and Apple bundle identifier are unchanged. The Android debug/profile
manifests retain their tooling-only network permission.

For Apple validation later, use supported macOS/Xcode and CocoaPods,
resolve the actual iOS plugin graph and lockfile, check lifecycle and Files
picker behavior, validate iPhone and iPad layouts and build for simulator.
No Apple build has been run and no signing team or device family was changed.

## Evidence and remaining gates

The source was fetched at audited revision c9f36d13e9d6731f9175253a9b7cd3e3ed313730.
Available environment was Linux with OpenJDK 21.0.13.1 and no Flutter, Dart,
Android SDK/adb, Gradle installation, Xcode or GnuCash Desktop. Static checks:
Gradle wrapper SHA-256 and shell syntax; XML/plist and YAML parsing; git diff
whitespace check, source/API review. No real Flutter analyzer, test, solver,
build or device results are claimed. All acceptance criteria remain open
until verified; a successful debug build alone is not release readiness.
