# PolicyLens Week 9 safety report

**2027-01-02 · fix/week9-safety · Local implementation only**

The changes cover authenticated AI usage, quota enforcement and trusted persistence. They build on the existing [Week 9 stability work](WEEK9_STABILITY_REPORT.md). No live APIs, credentials, migration execution, deployment, commit or push were involved. The live backend's protection remains unverified.

## Request and quota behavior

- `supabase/functions/analyze-policy/index.ts` verifies the bearer token through Supabase Auth. Missing, invalid, anonymous and unverified identities receive HTTP 401 before provider access. The handler uses the verified user ID and ignores any caller-supplied owner or quota flags.
- `supabase/functions/_shared/provider_guard.js` wraps the Tavily search and extraction calls and Gemini generation. Each outbound request waits for a positive reservation. Quota lookup errors stop processing with HTTP 503. Local limits and upstream throttling return HTTP 429 with English and Arabic messages. A throttle cannot trigger additional extraction fallback.
- `supabase/migrations/20270102000100_week9_analysis_safety.sql` adds the backend-only `reserve_policy_call` RPC. It locks the singleton budget row with `FOR UPDATE`, checks capacity and updates the counters in one transaction. Concurrent reservations serialize across users. A rejected reservation increments neither counter. No database lock spans provider I/O.
- The first provider call of a new analysis reserves one user analysis and one shared call. Further calls within that request reserve shared capacity only. A direct extraction followed by Gemini costs one user analysis and two shared calls. A pasted policy sent straight to Gemini costs one of each. Retries submitted as new requests count again. Failed provider attempts retain their reservations. A shared limit reached mid-analysis can stop generation after extraction.
- Saving, listing and reopening saved reports use the existing database paths and make no AI reservations. No caching was added.

### Configuration

A database administrator can adjust the single row of `policylens_private.provider_budget`. Both limits accept nonnegative integers. Zero blocks new reservations for that budget. Counters reset lazily at the UTC date boundary.

| Setting | Initial value | Unit |
|---|---:|---|
| `user_daily_limit` | 5 | New analyses per authenticated user per UTC day |
| `shared_daily_limit` | 100 | Combined Tavily and Gemini HTTP calls per UTC day across users |

The shared default is a proposed starting value because no actual plan allowance was provided. Confirm it against both provider plans before testing. It counts requests, not tokens, credits or cost. The shared row prioritizes correctness at MVP scale and can limit throughput under high load.

## Persistence and client changes

- The new migration removes the old five-argument `store_policy_analysis` function. Only the service role receives execute permission on the replacement and the quota RPC among application roles. Both use a fixed empty search path. The Edge handler uses an independent backend client without forwarding the user's authorization header. It calls storage after normalization, schema checks, quotation validation and rejection of error results.
- The storage function checks the owner against non-anonymous auth users. Existing report, child and bookmark RLS policies remain unchanged. The service role is a trusted boundary. Full model and quotation validation occurs in the Edge handler, so other privileged code must not pass arbitrary client JSON to this RPC.
- Known apps retain their catalog foreign key. Unknown names go into `analyses.custom_application_name` under owner RLS. A constraint requires exactly one application identity. The storage path no longer inserts custom names into the public catalog. Existing catalog entries were left unchanged. Review potentially sensitive historical entries separately because their provenance cannot be inferred safely from names alone.
- `lib/services/supabase_service.dart` restores custom labels when the catalog relationship is null. `lib/analysis/models.dart`, `lib/analysis/supabase_analysis_service.dart` and `lib/presentation/view_models/lens_view_model.dart` retain both localized messages and resolve them using the current UI language, including after a language switch.

## Offline verification

| Check | Result |
|---|---|
| `flutter analyze --no-pub` | Exit 1. No errors. Two warnings for the existing unused splash variable and widget-test import, and two informational brace findings in the report decoder. |
| `supabase/tests/provider_guard_test.js` | 4 passed in an isolated V8 harness with mocked identity, reservation and send functions. The harness supplied a test registrar and loaded the helper and tests together. Deno module loading and the full Edge handler were not executed. |
| `flutter test --no-pub -r expanded test/week9_safety_test.dart test/week9_flow_test.dart` | 7 passed. Includes HTTP 401, 429 and 503 locale switching, private-label retrieval over read-only endpoints, repeated saves, reopening and bilingual evidence review. |
| `flutter test --no-pub -r expanded` | 27 passed, 12 failed. Same failures as the stability baseline. Two demo tests, six policy-flow tests, two catalog tests and two widget tests. No existing tests were removed or suppressed. |
| `supabase/tests/week9_safety.sql` | Added, unexecuted. Rollback-only checks for RPC grants, removal of the old signature, fifth/sixth analysis boundary, shared quota and continuation accounting, denied reservations, UTC rollover, private labels, bookmarks and cross-owner reads. |
| `git diff --check` | Passed for tracked changes. |

## Team review before real-user testing

1. **Resolve the existing migration-history conflict.** Both `20261231001400_allow_combined_policy_source_urls.sql` and `20261231001400_combined_policy_analysis.sql` use version `20261231001400`. Compare recorded history and effective constraints before deciding on any corrective migration. Neither historical file was edited. The new migration has a distinct version.
2. In a disposable Supabase environment with two synthetic non-anonymous users, validate fresh and upgrade paths. Run the new SQL test and existing ownership suite. Confirm the previous signature is gone and clients cannot invoke either privileged function or read counters.
3. **Verify concurrency in PostgreSQL.** With one user slot left and ample shared capacity, hold an accepted first-call reservation in transaction A. Start another for the same user in session B. B must wait and then return USER_LIMIT after A commits. Repeat with different users and one shared slot left, expecting SHARED_LIMIT. Repeat with A rolling back, expecting B to succeed. Check both counters after each case. These races were reviewed statically and remain unexecuted.
4. Type-check and test the Edge handler in the target Deno environment with stub providers. Verify anonymous rejection, denial before outbound traffic, fallback throttling, invalid-output rejection and genuine saved-report ownership. Coordinate the migration, Edge handler and Flutter rollout because the storage signature and custom-report decoding change together. Avoid serving traffic with mismatched versions.
5. Separate stability concerns around account transitions and document attribution remain open. This change does not address them or establish production readiness.
