# Week 9 evidence integrity report

**PolicyLens · 2027-01-02 · Local backend changes only**

The [final development audit](FINAL_DEVELOPMENT_AUDIT.md) identified a case where the only returned document could be attributed to both policies. The backend now tracks documents separately through extraction, model input, quotation validation and coverage reporting. All 17 evidence helper tests and four existing provider-guard tests passed offline. Full Edge execution remains unverified.

## Changes

| File | Implementation |
|---|---|
| `supabase/functions/analyze-policy/index.ts` | Routes direct URL, combined and store extraction through URL-based matching. Sends structured document excerpts to Gemini. Populates source URLs only from accepted extraction results. Keeps the authenticated quota guard and backend-only save path. |
| `supabase/functions/_shared/policy_documents.js` | Matches exact URLs, separates policy types, handles retrieval failures, prepares excerpts, binds quotations to their documents, derives citation locations and adds bilingual coverage issues. |
| `supabase/functions/_shared/policy_analysis_contract.ts` | Updates the model instructions, rejects duplicate or unresolved concern references and validates document-specific evidence before returning or saving results. |
| `supabase/tests/policy_documents_test.js` | Adds 17 offline cases using synthetic text, URLs and provider responses. |

## Source and quotation guarantees

- A requested URL needs one matching extraction row with nonblank text. Response order has no effect. Unmatched redirects, missing URLs and duplicate results cannot be assigned by position. This conservative rule can exclude a legitimate redirect or a differently normalized URL.
- The requested policy scope filters the documents. Duplicate input types or URLs are rejected. Conflicting path or heading hints disqualify a result. Store discovery requires an application title match and a policy-type hint. Discovery cannot reuse the other policy's URL. Identical bodies attributed to both types are rejected as ambiguous.
- The Gemini-only schema uses a document type on each concern and a constrained reference in its evidence. Both must identify the same available document. The original quotation must be a nonblank, exact substring of one supplied excerpt and the corresponding original body. Model-generated labels, URLs and omitted passages cannot serve as quotation evidence.
- The backend removes the internal concern field and derives the existing string `source_location` from the bilingual document label, first matching line and actual URL when present. Pasted text has no URL. Incorrect references or fabricated quotations trigger `INVALID_MODEL_OUTPUT` before persistence.
- An exact match establishes textual presence only. Publisher identity, the semantic interpretation of a quote and document classification from ambiguous source material remain unverified. Source verification remains false. No publication date, version or official status is inferred.

## Partial results and safety

When one requested document is missing, the usable document continues to analysis. A non-error result becomes `partial` with a bilingual `POLICY_NOT_FOUND` issue naming the missing policy. Existing findings and issues remain. A single unclassified source submitted for both documents or a source shortened to excerpts receives a bilingual `INSUFFICIENT_POLICY` issue. Full retrieval through fallback can still produce success. No usable source produces an error.

Ordinary fallback errors preserve usable sources. Authentication failures, exhausted budgets, quota-service errors and upstream throttling stop provider work. These failures cannot be bypassed to generate a partial report. The existing trusted storage RPC remains after validation and receives the verified account ID. No public schema, migration, quota setting, provider, Flutter screen or caching changes were made in this step.

## Offline verification

| Check | Result |
|---|---|
| Document and evidence tests | **17 passed, 0 failed** |
| Existing provider guard tests | **4 passed, 0 failed** |
| Public JSON contract | The documented and backend schema files remain byte-identical. The model-specific schema is generated from a copy. |
| Tracked diff whitespace check | `git diff --check` passed. |

Cases include reordered responses, missing first result, ambiguous or wrong URLs, conflicting policy labels, identical bodies, single-policy scope, missing and successful fallback, bilingual partial reports, existing issue preservation, incorrect attribution, fabricated text, omitted or stitched excerpts, pasted input and quota reservation during recovery.

The tests ran in an isolated V8 harness that loaded the JavaScript helpers and fixtures together, supplied a test registrar and injected the repository JSON schema. Deno was unavailable. The harness did not execute the TypeScript handler, Ajv integration, actual Gemini schema acceptance, Tavily or SQL persistence. No credentials or live APIs were used. No migrations were applied and nothing was deployed, committed or pushed.

In a Deno environment with local dependencies available, run `deno test --cached-only supabase/tests/policy_documents_test.js supabase/tests/provider_guard_test.js`. Before release, verify the complete handler with stubbed providers and storage. Confirm that a terms-only extraction for a combined request saves a partial report with only the terms URL, and that a fabricated or cross-document quotation results in zero writes.
