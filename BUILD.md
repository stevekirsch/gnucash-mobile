# Android 17 build migration

Status (2026-12-26): **toolchain migration compiled successfully on GitHub Actions; runtime and release-readiness validation pending**. See
[MODERNIZATION.md](MODERNIZATION.md) and [AUDIT.md](AUDIT.md). Do not install
this branch over an existing financial-data-bearing installation or use it
with real financial data. The persistence/deletion and desktop CSV mapping
release blockers in the audit are not all resolved.

## Candidate toolchain

| Component | Version / policy |
| --- | --- |
| Flutter | 3.50.0 stable (framework revision ab2912035e160d9cad6306df307576da6128ebdb) |
| Dart | 3.14 bundled with Flutter |
| Android SDK | compile API 37.0 (package platforms;android-37.0), target API 37; minimum API 24 (Flutter supported floor) |
| AGP | 9.3.1 |
| Gradle | 9.5.0, binary distribution |
| Kotlin Gradle Plugin | 2.4.20; temporary Flutter 3.50 template legacy compatibility flags |
| Java | Temurin 17.0.21.1 validated on runner; JDK 17 or supported newer |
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

Exact direct package versions and the real solver-produced pubspec.lock
are now committed. The original 2021 lock retained platform 3.0.2 (removed
packageRoot API) and file 6.1.2 (removed/incompatible File.create contracts).
A fresh `flutter pub upgrade` under the exact direct constraints resolved
84 packages including platform 3.2.0 and file 7.0.1. CI now enforces this
lockfile instead of upgrading on each run. Do not hand-edit its hashes.
Apple Podfile.lock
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
37.0 (sdkmanager "platforms;android-37.0" "build-tools;37.0.0"), suitable build tools and emulator/system image. Ensure Flutter is on
PATH and set JAVA_HOME consistently. Accept Android SDK licenses via
`flutter doctor --android-licenses`. Do not override Flutter checks.

From the repository root on the maintenance branch:

```powershell
git status --short --branch
flutter --version
dart --version
java -version
flutter doctor -v
flutter pub get --enforce-lockfile
flutter pub outdated
flutter pub deps --style=compact
flutter analyze --no-fatal-infos
flutter test
flutter build apk --debug
flutter build apk --release
```

Use `dart format --output=none --set-exit-if-changed lib test` to verify formatting. The committed Flutter-generated lockfile is required for reproducible builds.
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

Source audit baseline: c9f36d13e9d6731f9175253a9b7cd3e3ed313730.
Validation: [GitHub Actions run 51985700744](https://github.com/stevekirsch/gnucash-mobile/actions/runs/51985700744)
at commit 363e7250f2f52e372fbc4e16a21c8fcef6e2afec, with the resolver-generated
lock and formatter patch from that exact run subsequently committed.

| Check | Observed result |
| --- | --- |
| Flutter/Dart/JDK | Flutter 3.50.0 at ab2912035e, Dart 3.14.0, Temurin 17.0.21.1 |
| Dependency resolution | Passed; 84 entries, actual lockfile retained |
| Dart format lib test | Passed; runner-produced patch retained |
| Flutter analyze --no-fatal-infos | Passed; 12 informational deprecations for bundled Material/Cupertino imports or localization delegates; zero warnings/errors |
| Flutter test --no-pub | Passed; 4 synthetic tests |
| SDK manager | Installed platforms;android-37.0 and build-tools;37.0.0 |
| flutter build apk --debug --no-pub | Passed; app-debug.apk |
| flutter build apk --release --no-pub | Passed; app-release.apk, 52.6 MB; unsigned without owner keystore |
| APK inspection, signing, installation and actual Android 17 runtime | Not yet validated; workflow now checks APK target and identity on subsequent runs |
| GnuCash Desktop round trip, data integrity and full SCA/native scan | Pending |
| macOS/Xcode/iOS/iPadOS | Deferred; explicit native build and runtime testing required |

The previous three CI runs uncovered SDK manager PATH, API 37.0 package
naming, and Dart transitive package incompatibility issues; these were
corrected without reducing Android target or bypassing tool validation.
The resolved graph includes archive 4.8.3 (the audited archive advisories
were fixed before this version), file_picker 13.6.3, android_file_picker
2.4.1, file_picker_darwin 2.7.1 and shared_preferences_android 2.5.5.
This is not evidence of a full security scan. The endorsed Apple packages
path_provider_foundation 2.6.1 and shared_preferences_foundation 2.6.2
remain included. The Apple Podfile.lock is historical and unvalidated.

Flutter 3.50's bundled Material and Cupertino imports/delegates are
deprecated but still work in this release. Retaining them avoids an
unnecessary UI-library migration now; CI permits informational diagnostics
but still fails on warnings/errors. Flutter's template AGP 9 legacy Kotlin
and DSL flags also produce a forward-compatibility warning; migrate after
verifying all native plugins. No production release is signed or published.
