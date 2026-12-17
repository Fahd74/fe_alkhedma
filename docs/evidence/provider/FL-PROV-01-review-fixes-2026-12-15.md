# FL-PROV-01 review-fix evidence — 15 Dec 2026

**Owner:** Alaa
**Related review:** Fahd's review of merged PR #43
**Status:** Implemented — Not Verified

## Automated coverage added

- Editing coverage asserts that only the coverage section is saved and service, price, and schedule values remain unchanged.
- Replacing a service asserts that one selected service representation is saved through the service section.
- Canceling a section edit restores the saved service and price values.
- Provider Cubit error scenarios cover server validation (422 with field errors), forbidden (403), network failure, and timeout. Each asserts that edited input remains available after failure.
- Server field errors are shown inline only when their keys match a Provider form field; unknown keys remain available through the section-level API message.

These tests were added but could not be executed successfully in the available local toolchain.

## Verification results

| Check | Result | Evidence / limitation |
|---|---|---|
| `dart format lib/features/provider_setup/application/provider_setup_cubit.dart test/features/provider_setup/provider_setup_test.dart` | Passed | Both changed Dart files were formatted. |
| `git diff --check` | Passed | No whitespace errors. |
| `flutter test test/features/provider_setup/provider_setup_test.dart` | Blocked | Dependency resolution reports installed Dart 3.11.5; locked `firebase_messaging 17.1.0` requires Dart >=3.12. |
| `flutter test --no-pub test/features/provider_setup/provider_setup_test.dart` | Blocked | Existing package config points to Flutter sources requiring language version 3.13 and packages requiring 3.14; installed Dart supports only 3.11. The test suite did not run. |
| `flutter analyze --no-pub` | Blocked / no result | The same SDK mismatch emitted Flutter/package language-version errors. No clean analyzer result is available for this follow-up. |
| Android/Figma screenshot comparison | Not Run | `flutter devices` found Windows, Chrome, and Edge only; no Android emulator or device was connected. No visual comparison is claimed. |
| Authenticated real API read/write | Blocked | `SH-API-02` was merged into `main` (PR #44 is merged), but PR #44 explicitly records that Firebase Auth token-provider DI was not wired or verified. The Provider screen also creates `AuthTokenInterceptor()` without a token provider, and no authenticated non-production test environment/account is available to this run. The current Task Register still says `Not Started`, which is stale against the merged PR. Do not treat mocked repository/Cubit tests as live API integration. |

## Analyzer deprecation baseline

The previously reported five `material.dart` deprecation info messages break down as follows:

- Three imports predate PR #43: `lib/core/router/app_router.dart`, `lib/core/tokens/app_typography.dart`, and `lib/core/widgets/app_text_field.dart` (their imports are attributed to earlier commits by `git blame`).
- Two imports were added by PR #43: `lib/features/provider_setup/presentation/provider_setup_screen.dart` and `test/features/provider_setup/provider_setup_test.dart` (both lines are attributed to commit `a23f602`, merged as PR #43).
- This follow-up adds no `material.dart` imports. Because the current analyzer cannot run with the installed SDK, this statement identifies the source of the previously reported five messages; it does not certify that no other diagnostics exist.

## Handoff

Keep the follow-up PR in Draft until the focused tests and analyzer run with a compatible Flutter/Dart SDK. Visual Android review and real API integration remain explicitly Not Run / Blocked as described above.
