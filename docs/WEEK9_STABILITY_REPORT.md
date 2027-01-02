# PolicyLens Week 9 stability report

**MVP Sprint 2 · 2 January 2027 · Branch `feat/application-policy-urls`**

**The three focused offline tests passed. Live end-to-end readiness remains unverified.** The sprint addressed two Flutter defects affecting policy discovery and saved reports. The existing Supabase, Tavily and Gemini integration remains in place. No database or Edge Function changes or deployments were made.

## Completed fixes and modified files

| File | Change |
|---|---|
| `lib/analysis/supabase_analysis_service.dart` | The catalog preload and direct lookup now check Apple and Google store links. When direct policy links are absent but a store link exists, Flutter sends an automatic request to the existing analysis function. Direct links still use combined analysis. Apps without either kind of link retain the paste fallback. |
| `lib/presentation/view_models/lens_view_model.dart` | Saved state, history loading, saving and removal now use the analysis ID. Previously, a second report for the same application and policy could appear saved before bookmarking, and an older report could overwrite the newer one in memory during reload. |
| `lib/presentation/screens/my_analyses_screen.dart` | History cards and search read application and policy metadata from each saved report. Separate report IDs can share the same display name and policy. |
| `test/week9_flow_test.dart` (new) | Added two mocked HTTP flow tests for direct and store-only links, plus a widget test for bilingual summaries and original quotation review. |

## Verification results

These results come from the completed Sprint 2 runs. The checks were not rerun while writing this report.

| Command | Result |
|---|---|
| `flutter analyze --no-pub` | Exit 1. Zero errors, two warnings and three informational findings, down from seven findings in the audit. |
| `flutter test --no-pub -r expanded test/week9_flow_test.dart` | Exit 0. All three focused tests passed. |
| `flutter test --no-pub -r expanded` | Exit 1. 23 passed and 12 failed. The audit baseline was 20 passed and 12 failed. The same 12 failures remain. |

The warnings concern an unused local in `lib/presentation/screens/splash_screen.dart:7` and an unused import in `test/widget_test.dart:4`. The three informational findings concern missing braces in `lib/analysis/supabase_analysis_service.dart:126,130,137`.

### Remaining test failures

| Test file | Failed | Observed mismatch |
|---|---:|---|
| `test/analysis_test.dart` | 2 | Expected demo availability and sample-data notices were absent. |
| `test/policy_flow_test.dart` | 6 | Five corrected inputs stayed on the source screen with an analysis error. The preview test did not find the loading screen. |
| `test/application_catalog_test.dart` | 2 | The URL-paste action was absent and custom search selected automatic mode instead of URL mode. |
| `test/widget_test.dart` | 2 | The service fake lacked the client required at startup. The guest test could not find Get Started. |

No existing tests were removed, disabled or changed. These failures include test setup and behavior mismatches. They do not establish twelve separate production defects.

## Core path readiness

| Step | Offline evidence | Still to verify |
|---|---|---|
| 1. Sign in | The password sign-in service received a mocked session. The view model recognized the signed-in user. | Login screen through actual authentication and session restoration. |
| 2. Search and select | An Arabic query found the fixture application. The view model selected it and requested both documents. | Device interaction with the deployed catalog and a known public privacy policy. |
| 3. Analyze a real policy | Tests checked the outgoing direct privacy link and automatic store-only requests. | Actual Tavily extraction, correct source selection and Gemini generation. The mocked response cannot establish any of these. |
| 4. Display a bilingual report | A widget test rendered an English summary and switched to Arabic using a structured fixture. | Translation quality and completeness of a real report. |
| 5. Review the result | The concern screen expanded to display the fixture's original quotation. | Compare real quotations, source locations and guidance with the correct publisher document. |
| 6. Save and reopen | Each flow saved two reports for the same application, reloaded mocked history and reopened the newest ID without another analysis call. | Confirm both reports persist after restart and remain accessible only to their owner. |

**Submission gate.** In an authorized test environment, confirm the deployed function and database support the expected request and response formats. Run the six steps on a device using a known public policy. Record the source, bilingual findings, quotation check and reopen result. The local audit identified two migrations sharing version `20261231001400`. Verify the effective combined-policy and multiple-URL constraints before relying on persistence. No live API calls were made during this work.

## Blockers before real-user testing

These findings come from the [local technical audit](FINAL_DEVELOPMENT_AUDIT.md). Deployed controls remain unverified.

1. **Quota and cost protection.** No server-side per-user, guest or shared budget enforcement was found. Add limits before provider calls, bound concurrent work and prevent duplicate submissions from consuming quota. Upstream rate errors alone cannot protect the budget.
2. **Privileged writes and privacy.** The authenticated storage RPC accepts caller-supplied report data outside the Edge validation path. Restrict writes to validated results, enforce ownership and keep private custom application labels out of the public catalog.
3. **Account isolation.** Late history and save responses can repopulate state after logout. Bind asynchronous results to the active session, clear sensitive state and test rapid account switching. Analysis IDs alone do not address this risk.
4. **Evidence integrity.** Combined extraction can associate returned text with the wrong URL when a document is missing. Verify document identity, flag partial coverage and check quotations against the correct document before users rely on the guidance.

## Deferred tasks

Analysis caching and expiry, password reset, pagination, UI redesign, additional providers, subscription and credit features, and unrelated demo improvements remain outside the Week 9 core path. Track the existing test failures and analyzer findings separately. Reprioritize any failure reproduced in the signed-in submission flow.
