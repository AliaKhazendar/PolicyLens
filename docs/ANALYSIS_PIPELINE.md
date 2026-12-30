# User-scoped analysis caching

This is a proposal for the future backend. The current Flutter preview stays local and illustrative. No migration, provider call or live database change is part of this design.

## Before any provider call

1. Verify the caller's Supabase session on the server. Require a permanent account with `is_anonymous = false` and derive the owner UUID from the verified identity. Ignore any supplied owner ID. Guests, anonymous sessions and samples stay outside this pipeline.
2. Resolve the selected application to a real `applications.id`. A display name, catalog position or shared placeholder cannot identify a private report. Reject unresolved IDs. Validate the policy type and determine the actual source.
3. Establish source identity and version as described below. Query Supabase with the caller's JWT under existing RLS, explicitly filtering by owner and the full key. A lookup error stops the request. Only a confirmed miss or an authorized refresh may proceed to reservation.
4. On a hit, return the stored analysis UUID and its report. Do not insert an analysis, call the provider, change timestamps or create a bookmark. On a miss, reserve work atomically before contacting the provider.

## Match and freshness rules

The key is `(user_id, application_id, policy_type, source_type, source_fingerprint)`. Compute the fingerprint server-side as SHA-256 of an unambiguous, length-prefixed encoding of the following fields. Include a format revision and the owner UUID to scope digests to one account.

| Effective source | Identity and version inputs | Validity |
| --- | --- | --- |
| URL | Approved canonical policy URL, trusted source version if available, and digest of the exact policy content supplied for analysis | Server setting `ONLINE_POLICY_CACHE_TTL_SECONDS` defaults to 604800 (7 days) |
| Submitted text | Digest of the exact UTF-8 submission, preserving whitespace and punctuation, plus any trusted version | Reuse while identical unless refreshed |

Encode a missing version distinctly. A newly available, changed or missing version must never act as a wildcard. Do not persist raw submissions for matching or log private inputs. Preserve meaningful URL differences. Respect the existing URL constraint and reject unsupported URLs instead of stripping identity-bearing components.

Revalidate online content before reuse, even within seven days. A trustworthy unchanged version can confirm a previously established content digest when available. Otherwise fetch and hash the policy again. Analyze the same bytes used for the lookup. If freshness cannot be established, report a retryable source error. A changed digest or version is a miss even at the same URL.

Require `status = 'complete'`, effective `source_type` of `url` or `text` and a non-null matching fingerprint. A URL request that produced a sample is a demo. The existing `verified` flag describes official provenance, so it cannot determine cache eligibility. Reports contain both languages and can be reused across locale changes.

Select the newest matching completion by `updated_at DESC, id DESC`. For URLs require a nonnegative age strictly below the configured TTL using database time. Zero disables online reuse, invalid or negative settings fail configuration. Expiry never deletes history. Explicit refresh bypasses completed hits even for identical text and revalidates the source.

Load `analysis_summary`, `report_sections`, `privacy_concerns`, `policy_evidence` and `decision_guidance` through the owned parent ID. Preserve position order, evidence links, translations and verification flags. Validate the [report invariants](DATABASE_SCHEMA.md) before returning. Treat incomplete data as unusable and surface an integrity error. Recheck ownership on every poll and report read. Discard pending results and clear private client state on account change or logout.

## Concurrent misses and refreshes

Use one backend reservation path across devices and workers. Flutter request cancellation alone cannot prevent duplicate billing.

1. In a short PostgreSQL transaction take a transaction-scoped advisory lock derived from the full key. Use full equality predicates for all reads, regardless of lock hash collisions. Recheck the cache under the lock using a fresh statement snapshot. For refresh, remember the latest matching completion ID observed at request start and accept a newer valid completion produced while waiting.
2. Join an existing live matching request in `preparing`, `reviewing` or `opening`, including for simultaneous refreshes. Return its owned ID for polling. Otherwise insert one fresh `preparing` row with the key and commit. Only the inserting worker may call the provider. Never hold a transaction open during network I/O.
3. Use the analysis UUID as the provider idempotency key where supported. Heartbeat active rows using the existing update trigger. Under the same lock, reconcile overdue work before retrying. If the provider outcome is unknown, avoid automatic resubmission until reconciled. Mark abandoned work failed before reserving a replacement. Without provider idempotency, a crash after dispatch prevents a guarantee of exactly one external call.
4. In one transaction lock the owned active row, verify its ID, key and active status, validate and insert all report children, then mark it complete. Reject late writes from failed workers. On failure roll back partial results and mark the active row failed. Preserve every previous completion and its `saved_reports` links. A refresh produces a new UUID and never retargets a bookmark.

Privileged writes must independently enforce the verified owner and full key because service-role access bypasses RLS. Keep credentials server-side. Preserve all current grants, RLS policies and terminal-row protections.

## Minimal schema proposal

Reviewed the [local migration](../supabase/migrations/20261229000100_policy_lens.sql) and [ownership tests](../supabase/tests/ownership.sql) as the schema reference. The live schema has not been inspected.

- Add one nullable `analyses.source_fingerprint bytea` with a 32-byte length check for non-null values. Set it at reservation and keep it fixed. Leave historical and sample rows null and ineligible. The composite digest covers source identity and version without storing private text or adding separate version columns.
- Add one non-unique partial B-tree index on `analyses (user_id, application_id, policy_type, source_type, source_fingerprint, updated_at DESC, id DESC)` where `source_fingerprint IS NOT NULL AND status <> 'failed'`. Include this predicate in lookup queries. Existing history and application indexes lack the full match key. The reservation lock serializes inserts while allowing repeated historical completions.
- Reuse `updated_at` as completion time because the trigger stamps the final transition and blocks terminal edits. Compute expiry from configuration. No cache table, expiry column, demo flag, new status or global uniqueness constraint is needed.

## Acceptance checks for implementation

| Scenario | Expected outcome |
| --- | --- |
| Same owner and key, valid report, locale switched | Same UUID and bilingual children, zero provider calls and zero inserts |
| Different owner, forged owner or foreign report ID | No foreign data or shared work, including polling and child reads |
| Different app, policy, URL, text, version or content | Separate work even within the TTL |
| URL just before expiry, at expiry, and with a shorter configured TTL | Hit before the boundary, miss at or beyond it |
| Sample fallback, failed row or legacy null fingerprint | Never returned as a cached success |
| Concurrent misses or concurrent refreshes across workers | One reservation and one provider dispatch per overlapping operation |
| Refresh fails or worker loses its lease | No partial report or late completion, previous saved UUID remains readable |
| Logout during lookup or database read error | No private result displayed and no fallback provider call |
