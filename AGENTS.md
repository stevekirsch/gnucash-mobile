# AGENTS.md

## Purpose and required reading

These instructions apply throughout this repository. Before planning or changing code, read README.md and MODERNIZATION.md (the current modernization initiative). Inspect relevant source, tests, dependency manifests and platform configuration. Treat documented scope and acceptance criteria as requirements; do not assume unchecked criteria are satisfied. Ask for clarification when a material decision is not covered.

## Product and architecture

- GnuCash Desktop is the authoritative ledger. This application is a lightweight offline transaction recorder with account-tree import and GnuCash-compatible CSV export.
- Preserve existing workflows, interoperability and user data unless an explicitly approved change requires otherwise.
- Maintain Flutter portability across Android, iOS and iPadOS. Prefer maintained cross-platform packages and shared Dart logic; isolate unavoidable native code behind common interfaces. Do not introduce unnecessary Apple build or feature-parity barriers.
- Platform-specific validation priorities are defined by the active initiative. Deferred testing is not permission to break portability.

## Engineering discipline

- Make the smallest justified changes within the requested scope. Avoid unrelated refactoring, feature additions and dependency churn.
- Follow existing project conventions where compatible with supported Dart/Flutter practices. Use sound null safety and explicit asynchronous error handling.
- Verify toolchain and dependency compatibility before upgrading. Preserve reproducible dependency resolution and document material version changes.
- Do not change application identity, licensing, data formats or architectural boundaries without explicit approval when the change is material.

## Financial data integrity and security

- Await persistence and export operations; never report success prematurely. Handle cancellation, invalid input and failures without losing existing data.
- Validate imports before replacing data. Use recovery-safe writes where appropriate, exact transaction identifiers and CSV-aware parsing and serialization.
- Preserve balanced transactions, account mappings, dates, amounts and CSV interoperability. Export success is not confirmation of desktop import.
- Follow the active initiative's destructive-operation safeguards. Never silently discard transactions.
- Use least-privilege platform permissions and user-authorized file access. Avoid unnecessary network access and sensitive logging.
- Never commit real financial records, credentials, signing keys or local secrets. Use synthetic test fixtures. Review dependency and platform security implications.

## Workflow and Git

- Inspect the current branch, working tree and relevant diffs before editing. Preserve unrelated user changes.
- Use the designated initiative branch (currently maintenance/android-17). Do not commit directly to main, merge, force-push or publish releases without authorization.
- Keep changes focused and reviewable. Separate build migration, correctness fixes and tests where practical.
- Do not perform destructive repository or data operations without explicit approval.

## Validation

- Add focused regression tests for changed behavior, especially persistence, import/export and transaction integrity.
- Run applicable checks using the project's supported toolchain: flutter analyze, flutter test and relevant platform builds. Use dart format on changed Dart files where appropriate.
- Validate CSV interoperability with a disposable GnuCash Desktop book when relevant. Use synthetic data.
- Record exact commands, toolchain versions, results and remaining risks. Clearly distinguish static inspection, automated tests, successful builds and actual device/runtime validation.
- Do not claim a platform is supported, secure or validated solely because shared code compiles. Report unavailable tooling and deferred platform tests explicitly.

## Documentation and completion

- Keep README.md, the active initiative document and relevant developer instructions consistent with approved changes.
- Update acceptance criteria only when supported by evidence. Do not silently relax requirements to mark work complete.
- Summarize changed files, rationale, tests, blockers and decisions requiring review. Identify any follow-up steps needed in the user's local environment.
- Keep this file durable and concise. Put initiative-specific scope, milestones and acceptance criteria in the initiative document rather than duplicating them here.
