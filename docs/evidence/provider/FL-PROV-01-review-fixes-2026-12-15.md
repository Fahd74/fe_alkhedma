# FL-PROV-01 review-fix evidence — 18 Dec 2026

**Owner:** Alaa
**Related review:** Fahd's review of PR #81
**Status:** Implemented — Not Verified

## Automated coverage added

- Editing coverage asserts that only the coverage section is saved and service, price, and schedule values remain unchanged.
- Replacing a service asserts that one selected service representation is saved through the service section.
- Canceling a section edit restores the saved service and price values.
- Provider Cubit error scenarios cover server validation (422 with field errors), forbidden (403), network failure, and timeout. Each asserts that edited input remains available after failure.
- Server field errors are translated from Provider wire keys (`startingPricePiastres`, `workingDays[...]`) to Provider form keys (`startingPriceEgp`, `weekdays`, `periods`).
- Known Provider validation codes are shown as Arabic field messages; unknown keys remain available through the section-level API message.
- The focused tests cover wire-key translation for price and nested schedule validation errors.

## Follow-up implementation

The Cubit now maps Provider API validation codes and field paths to Arabic, UI-safe messages. Raw English transport messages and unsupported wire fields are no longer rendered directly by the Provider form.

The focused Provider test suite now runs successfully in the available local toolchain.

## Verification results

| Check | Result | Evidence / limitation |
|---|---|---|
| `dart format lib/features/provider_setup/application/provider_setup_cubit.dart test/features/provider_setup/provider_setup_test.dart` | Passed | Both changed Dart files were formatted. |
| `git diff --check` | Passed | No whitespace errors. |
| `flutter test test/features/provider_setup/provider_setup_test.dart` | Passed | 10 Provider tests passed, including wire-key mapping, Arabic error mapping, edit retention and RTL screen coverage. |
| `flutter test` | Not rerun for this evidence update | The earlier full run had one unrelated Booking screen failure; it is tracked under FL-BOOK-01, not the Provider suite. |
| `flutter analyze` | Failed on repository baseline errors | 109 issues were reported. The blocking errors are in `lib/features/booking/data/booking_remote_data_source.dart` and `lib/features/booking/data/booking_repository_impl.dart` (stale Booking symbols and missing `dio`), outside the Provider changes. |
| Android/Figma screenshot comparison | Not Run | `flutter devices` found Windows, Chrome, and Edge only; no Android emulator or device was connected. No visual comparison is claimed. |
| Authenticated real API read/write | Not Run | No authenticated non-production API environment/account evidence was captured in this run. Mocked repository/Cubit tests do not prove live API integration. |

## Analyzer deprecation baseline

The previously reported five `material.dart` deprecation info messages break down as follows:

- Three imports predate PR #43: `lib/core/router/app_router.dart`, `lib/core/tokens/app_typography.dart`, and `lib/core/widgets/app_text_field.dart` (their imports are attributed to earlier commits by `git blame`).
- Two imports were added by PR #43: `lib/features/provider_setup/presentation/provider_setup_screen.dart` and `test/features/provider_setup/provider_setup_test.dart` (both lines are attributed to commit `a23f602`, merged as PR #43).
- This follow-up adds no `material.dart` imports. Because the current analyzer cannot run with the installed SDK, this statement identifies the source of the previously reported five messages; it does not certify that no other diagnostics exist.

## Handoff

Keep the follow-up PR in Draft until the unrelated Booking test failure is resolved, analyzer output is captured, and visual/API evidence is available. Android/Figma review and live API integration remain Not Run as described above.

## Current recheck — 19 Dec 2026

- `flutter test test/features/provider_setup/provider_setup_test.dart` passed all 10 tests on the current PR branch.
- `flutter analyze --no-pub` was rerun and reported the same 109 repository-baseline issues; the blocking diagnostics remain in the Booking remote-data layer, not the Provider changes.
