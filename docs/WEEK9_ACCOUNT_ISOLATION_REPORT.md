# Week 9 Flutter account isolation

**2027-01-02 · fix/week9-safety · Offline verification**

The Flutter account-transition fixes address the account-state risks in [the development audit](FINAL_DEVELOPMENT_AUDIT.md) and [the safety report](WEEK9_SAFETY_REPORT.md). All 15 new regression tests passed. Live authentication, session expiry on a device and server-side revocation remain unverified.

## Behavior

- On logout or account replacement, Flutter invalidates the current analysis and clears its result, saved reports, dates, open bookmark, input, custom selection, search and history filters, display name, concern selection, error messages, busy flags and route stack. The public catalog and language preference remain available.
- Each transition advances a local session counter. Analysis, history, save and removal callbacks check that counter and current SDK identity before updating state. An earlier request cannot clear a newer account's busy indicator, navigate away from a report or apply a stale authorization failure. The analysis service also stops pending catalog lookups from continuing to submission across sessions.
- Restored sessions are checked for expiry. The model subscribes to authentication changes, schedules an expiry check when the SDK supplies an expiry time, and reschedules on refresh. Same-account refresh preserves the report. An absent or expired account returns to Welcome. Current-session authorization failures initiate sign-out. Disposing the model cancels the timer and subscription.
- Logout discards private state immediately. If a remote error occurs after local session removal, the user stays signed out. If the SDK still has the same active account, the profile shows a bilingual failure message and allows retry. The active display name is restored in that case. A late logout completion cannot overwrite a replacement session.
- Screen identity includes the session counter. This discards form controllers even if both accounts visit the same route within one frame. Back navigation cannot restore a cleared private route.

## Files changed in this step

| Flutter file | Purpose |
|---|---|
| `lib/services/supabase_service.dart` | Expose auth events and session expiration time. |
| `lib/presentation/view_models/lens_view_model.dart` | Reconcile accounts, clear private state and navigation, guard asynchronous operations, handle logout and expiry. |
| `lib/analysis/analysis_session.dart` | Invalidate pending analysis and release the previous report. |
| `lib/analysis/supabase_analysis_service.dart` and `lib/analysis/models.dart` | Guard delayed automatic lookups and distinguish HTTP 401 from other failures. |
| `lib/main.dart` | Recreate screen state on account changes. |
| `lib/presentation/screens/login_screen.dart` and `lib/presentation/screens/create_account_screen.dart` | Check the returned user against the current SDK account before entering the app. |
| `lib/presentation/screens/profile_screen.dart` | Disable duplicate sign-out attempts and explain a failed logout using the existing profile screen. |
| `test/widget_test.dart` | Supply auth events and expiry in the existing test fake. Existing assertions remain intact. |
| `test/week9_account_isolation_test.dart` | Add mocked two-account and widget regressions. |

## Verification

| Check | Result |
|---|---|
| `flutter test --no-pub -r expanded test/week9_account_isolation_test.dart test/week9_safety_test.dart test/week9_flow_test.dart` | 22 passed, 0 failed. Includes 15 account-isolation tests and the seven preceding Week 9 tests. |
| `flutter test --no-pub -r expanded` | 42 passed, 12 failed. The safety report baseline was 27 passed, 12 failed. |
| `flutter analyze --no-pub` | Exit 1. No errors, two warnings and two informational findings. Existing unused splash variable, unused widget-test import and two report decoder brace notices. |
| `git diff --check` | Passed for tracked changes. |

The regressions cover private input clearing, system Back, a same-screen account replacement, A-to-B and A-to-B-to-A transitions, same-account re-login, delayed SDK events, stale successes and failures, concurrent account-specific busy states, expired restoration, refresh, authorization rejection and both logout failure outcomes.

### Remaining failures

The same 12 failures identified in the safety baseline remain. None was removed or suppressed.

- `test/analysis_test.dart` has two demo notice failures.
- `test/policy_flow_test.dart` has five corrected-input failures and one preview navigation failure.
- `test/application_catalog_test.dart` has two custom URL discovery failures.
- `test/widget_test.dart` has two failures involving the injected fake client's missing implementation and the guest welcome flow.

## Boundaries

These protections discard obsolete Flutter results. They cannot recall a request already sent or undo a completed server write. Before real-user testing, verify sign-out during a slow analysis, token refresh, expiration after backgrounding and rapid account switching on a device with authorized test accounts.

This step made no database, Edge Function, quota or UI design changes. Backend edits already present in the working tree belong to the preceding safety work. No credentials, live API calls, dependency installation, commit or push were used.
