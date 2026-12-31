# PolicyLens database · Phase 3A

## Subsequent contract fields

Apply the migrations in timestamp order. [The contract fields migration](../supabase/migrations/20261231001100_analysis_contract_fields.sql) adds nullable `analyses.document_version`, `published_at` (date), and `retrieved_at` (timestamp with time zone). It adds `analysis_issues` with `analysis_id`, zero-based `position`, `code`, `message_en`, and `message_ar`. Finished partial reports use status `partial` and can be saved. Response `success` maps to `complete`, `partial` to `partial`, and `error` to `failed`. The store-link migration also adds `store` as a requested source.

The original Phase 3A notes below describe the initial migration. See [the analysis contract](POLICY_ANALYSIS_CONTRACT.md) for the current response mapping.

One authenticated request creates one new `analyses` UUID, even when the user, application, policy and URL repeat. Only catalog metadata is shared. Never upsert by application, URL or content hash. Use the UUID to reopen a saved snapshot. Removing a bookmark preserves history.

## Model mapping and assumptions

- [Dart models](../lib/analysis/models.dart) define the enums and bilingual values. [AnalysisSession](../lib/analysis/analysis_session.dart) supplies the status vocabulary. Its preview timing does not prescribe server transitions.
- [LensViewModel](../lib/presentation/view_models/lens_view_model.dart) supplies the seven catalog entries, display name, language preference and session snapshots. Language is the only persisted preference here. Create a profile lazily after permanent sign-in. Auth owns identity and email.
- [MockAnalysisService](../lib/analysis/mock_analysis_service.dart) can return a sample for any input. Keep the request mode in `requested_source`. Initialize `source_type` to the requested mode, then set it to the actual report source before completion. Clear the URL for samples and text. Derive `isDemo` from the actual source.
- Only the future backend may persist a request. Verify the caller's permanent account and derive the owner from that identity. Reject anonymous sign-ins even with a valid session. Keep guest work ephemeral. After account creation and explicit Save, revalidate or regenerate the report server-side and create a new analysis and bookmark together. Never trust client-supplied findings.
- Insert results and mark the analysis complete in one transaction. The backend must validate a nonempty summary, one guidance row, one evidence row per concern, both translations, and unverified sample evidence. Foreign keys enforce parentage and maximum cardinality. They allow missing children during processing. Finished and failed headers reject updates. Write a fresh UUID for retries. Privileged operators can still change child data, so treat completed children as immutable.
- Store no raw input, credentials or API keys. Keep only short necessary evidence excerpts. Store an optional sanitized public HTTP(S) URL. Strip query strings, fragments and user info and omit sensitive paths or signed URLs. The SQL pattern is a basic format check. Validate URLs separately before any future fetch.

## Entity relationships

```mermaid
erDiagram
  AUTH_USERS ||--o| PROFILES : configures
  AUTH_USERS ||--o{ ANALYSES : owns
  APPLICATIONS ||--o{ ANALYSES : identifies
  ANALYSES ||--o{ ANALYSIS_SUMMARY : summarizes
  ANALYSES ||--o{ REPORT_SECTIONS : contains
  ANALYSES ||--o{ PRIVACY_CONCERNS : raises
  PRIVACY_CONCERNS ||--o| POLICY_EVIDENCE : supports
  ANALYSES |o--o{ POLICY_EVIDENCE : verifies
  ANALYSES ||--o| DECISION_GUIDANCE : suggests
  ANALYSES ||--o| SAVED_REPORTS : bookmarks
```

## Data dictionary

All fields are required unless marked optional. IDs are UUIDs. Times are `timestamptz` defaulting to the transaction time. Each localized field below denotes two text columns with suffixes `_en` and `_ar` matching `LocalizedText`. Positions are zero-based integers. Read each list in ascending position order.

| Table | Key and fields |
|---|---|
| auth.users | Supabase-managed identity keyed by id. |
| profiles | user_id PK and Auth FK defaults to auth.uid(). Optional display_name text (1–100 trimmed characters), preferred_language text en (default) or ar. |
| applications | Generated id PK. Localized name and category. Unique name_en maps to the current Dart application string. |
| analyses | Generated id PK. user_id Auth FK, application_id catalog FK. See below. |
| analysis_summary | PK (analysis_id, position). Localized body per summary item. No duplicate header summary. |
| report_sections | PK (analysis_id, position). Localized title and body. |
| privacy_concerns | PK (analysis_id, position). Localized title, explanation, example and precaution. priority smallint 0–2 matches mock values independently of display order. |
| policy_evidence | PK (analysis_id, concern_position) references the entire concern key. See evidence fields below. |
| decision_guidance | analysis_id PK and FK. Localized message. |
| saved_reports | analysis_id PK and FK. saved_at records explicit save time. Ownership follows the single parent. |

| Other analyses columns | Meaning |
|---|---|
| policy_type | Text privacy, terms, or both for a combined report. |
| requested_source, source_type | Text sample, url or text for requested and effective modes respectively. |
| source_url | Optional text for effective URL sources only. |
| status | Text preparing (default), reviewing, opening, complete or failed. |
| language | Text en or ar, the requested report locale at submission. |
| verified | Boolean source verification, default false, always false for samples. |
| created_at, updated_at | Creation and latest header update. A trigger sets updated_at on changes. |

## Evidence and verification

| Evidence column | Meaning |
|---|---|
| original_excerpt | Optional text copied verbatim in the source language. Preserve whitespace, punctuation and spelling. Required and nonblank for either positive verification flag. Leave null for illustrative wording without a real excerpt. |
| source_location | Required nonblank text identifying a section, paragraph, page or range. Use an explicit demo label for illustrative material. |
| wording_en, wording_ar | Required localized display wording for Dart PolicyEvidence. Keep translations independent of the original quote. |
| matches_submitted_text | Boolean default false. True means the backend found the exact excerpt in the user's submitted text. |
| verified | Boolean default false. True means the backend confirmed this excerpt against an official policy. Map this flag to Dart PolicyEvidence.verified. |
| requires_verified_source | Generated nullable boolean. Omit from writes. True for official evidence and null otherwise. |

The parent `analyses.verified` records official source verification. A pasted excerpt can match exactly while its provenance remains unknown. A verified official URL can supply verified evidence without any pasted text. False means no positive confirmation, including checks that were not performed.

The generated key and a composite foreign key to `analyses(id, verified)` require a verified parent for official evidence. A sample parent can never be verified. The database also blocks downgrading a source while official evidence refers to it. For unverified evidence, MATCH SIMPLE skips this extra check. The mandatory concern key always preserves ownership. The future backend must compare excerpts before discarding input and independently authenticate official sources. SQL enforces consistency of the flags and cannot establish that a quotation is genuine.

Deleting an Auth account cascades to its profile and analyses. Evidence follows its concern and also has the conditional source reference above. All ownership links cascade on deletion. Referenced applications cannot be deleted. Primary keys cover child lookups and cascades. Additional indexes support owner history by descending creation time with ID tie-breaker and catalog FK lookups.

## Access control

The [migration](../supabase/migrations/20261229000100_policy_lens.sql) revokes default client privileges and enables RLS on all nine tables. Catalog reads are public. Private policies require a matching Auth UID and an explicit false `is_anonymous` JWT claim. Missing claims fail closed. See [Supabase anonymous sign-ins](https://supabase.com/docs/guides/auth/auth-anonymous) and [RLS](https://supabase.com/docs/guides/database/postgres/row-level-security).

| Actor | Private access |
|---|---|
| anon or anonymous Auth session | None. |
| Permanent authenticated owner | Read own analyses and children via parent RLS. Read and insert own profile, update name and language only. Insert a bookmark for a completed own analysis and delete own bookmarks. |
| Other users | No visibility or writes. No child carries an independent owner that could conflict with the analysis. |
| Trusted backend | Service role bypasses RLS. Authorize each operation independently, scope queries by verified user ID and analysis ID, and keep privileged keys exclusively server-side. |

## Apply later in Supabase SQL Editor

1. Use a fresh disposable development project with Supabase Auth enabled. Check for existing public table names from the dictionary. Stop and reconcile collisions before applying.
2. Open SQL Editor and create a new query as postgres. Paste the entire [migration](../supabase/migrations/20261229000100_policy_lens.sql) including BEGIN and COMMIT.
3. Run once. On error roll back any open transaction and resolve the reported conflict. The migration is intentionally single-use.
4. Run the following checks. Expect nine rows with RLS true and seven applications.

```sql
select relname, relrowsecurity from pg_class
where relnamespace = 'public'::regnamespace and relname in
('profiles','applications','analyses','analysis_summary','report_sections',
 'privacy_concerns','policy_evidence','decision_guidance','saved_reports');
select count(*) from public.applications;
```

5. In Authentication → Users create two permanent test accounts in the disposable project. The test selects the first two permanent IDs in UUID order. Use only test identities.
6. In a fresh postgres query run [ownership.sql](../supabase/tests/ownership.sql) in full. It simulates Auth claims and switches database roles. Expect no exception and a final rollback. On failure run ROLLBACK if needed. Plain postgres queries alone bypass RLS.
7. The test covers same-app history, owner visibility across result tables, foreign bookmarks, profile spoofing, blocked result writes, mixed evidence keys, both guest modes and cascades. It checks exact whitespace preservation, required locations, missing excerpts, text-only matches, sample restrictions, official verification and source downgrades. Before production also exercise real issued JWTs through the API. This SQL test does not validate token issuance or backend authorization.

Recommended commit message — `feat(db): add Supabase schema and owner isolation for PolicyLens analyses`
