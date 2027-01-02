# PolicyLens final development audit

**2027-01-02 · Release recommendation — hold.** The repository contains a working design for authenticated bilingual analysis, persistence and bookmarks. The local checks fail. Report integrity, private data handling, quota protection and repeatable database installation need attention before release.

## Baseline and scope

Branch `feat/application-policy-urls`, HEAD `1be3d4c1128d8e8881c05ea779adc8cfbcbeee00` (Add store fallback and simplify saved analyses). Local history shows catalog and save integration in 2f585a7, saved-history refresh in cc72e87 and store fallback in HEAD. No remote fetch. Initial Git status had no tracked edits and two pre-existing untracked paths, PROJECT_STATUS.md and env. The latter was left unopened. No credentials inspected, dependencies installed, remote APIs exercised, SQL executed or deployments made.

IMPLEMENTED means a concrete local path exists. PARTIALLY IMPLEMENTED means a missing step or known limitation affects the feature. NOT IMPLEMENTED means no corresponding control was found in the reviewed paths. UNVERIFIED requires evidence outside this inspection. Line numbers refer to the inspected checkout. Path abbreviations below apply throughout.

- VM = `lib/presentation/view_models/lens_view_model.dart`, S = `lib/services/supabase_service.dart`, A = `lib/analysis/supabase_analysis_service.dart`, UI = `lib/presentation/screens/`.
- Edge = `supabase/functions/analyze-policy/index.ts`, Contract = `supabase/functions/_shared/policy_analysis_contract.ts`.
- SQL files reside in `supabase/migrations/`. Base = `20261229000100_policy_lens.sql`, Fields = `20261231001100_analysis_contract_fields.sql`, Store = `20261231001200_store_policy_analysis.sql`.

## Local implementation status

| Feature | Status | Evidence and limits |
|---|---|---|
| Password login | IMPLEMENTED | UI login_screen.dart:46–57 calls S signInWithPassword:14–18 and VM enter:185–193. |
| Registration | IMPLEMENTED | UI create_account_screen.dart:65–78 and S signUp:21–30. Confirmation delivery remains untested. |
| Logout | PARTIALLY IMPLEMENTED | VM logout:424–435 awaits S signOut:19 and clears navigation and snapshots. Pending operations and sensitive state survive, see P0. |
| Session restoration | PARTIALLY IMPLEMENTED | S initialize:146–179, currentUser:12, VM constructor:23–35 and lib/main.dart:66–71 restore Home at startup. No continuous auth-state reconciliation found. |
| Password reset | NOT IMPLEMENTED | UI forgot_password_screen.dart:14–26 previews navigation only. |
| Owner isolation and RLS | PARTIALLY IMPLEMENTED | Base:122–187 enables RLS, grants public catalog reads, restricts profiles and analyses to non-anonymous owners and child access through owned analyses. Fields:39–53 covers issues and saves. Store:4–23,52–53 creates a separate privileged write path. |
| Catalog loading, bilingual search, category and selection | IMPLEMENTED | S readApplications:182–186, VM loadApplications:103–127, results:251–262 and selectApp:195–198. In-memory substring filtering, no pagination. Local demo list when unconfigured. |
| Privacy and terms fields | IMPLEMENTED | 20261231000100_application_policy_urls.sql:3–5, catalog updates in versions 00200–00400, A _loadPolicyLinks:20–36 and analyze:40–65. Actual URL availability UNVERIFIED. |
| Apple and Google links | PARTIALLY IMPLEMENTED | 20261231000500_application_store_links.sql:3–5 and listing migrations 00600–00900. Edge:62–73,98–116,127–146 supports discovery. Flutter bypasses part of it. |
| Missing links | PARTIALLY IMPLEMENTED | 20261231001000_remove_applications_without_links.sql:3–9 deletes rows missing all four links. A:66–69 and VM:298–302 switch to paste when direct links are absent. Extraction failures take a different path. |
| Provider and model | IMPLEMENTED | Edge:157–180 calls Google Gemini generateContent, default **gemini-3.5-flash-lite**, overridden by GEMINI_MODEL. JSON schema, low thinking, 4,096 output tokens and 35-second timeout. Live model and availability UNVERIFIED. lib/main.dart:13–21,60–63 selects mock on missing or failed setup. VM preview:287–291 blocks mock submission. |
| Unified bilingual prompt | IMPLEMENTED | Contract systemPrompt:6–13 supplies one English/Arabic instruction set for both documents, treats source as data, requests balanced guidance and exact quotes. Edge:167 sends one generation request. Translation quality UNVERIFIED. |
| Extraction and fallback | PARTIALLY IMPLEMENTED | Edge tavily:35–41, handler:76–153 runs Tavily extract, optional search and re-extraction. Store discovery uses search heuristics. prepareModelSource:16–30,154–158 rejects over 500,000 characters and selects head/tail excerpts at 60,000 characters or 30,000 per labeled document for multiple documents. |
| Privacy, terms and combined analysis | PARTIALLY IMPLEMENTED | Edge:59–67,102–118,129–143 accepts privacy, terms or both. UI application_details_screen.dart:34–47 chooses both. VM enterCustomPolicy:227–239 sets privacy. A:49–65 sends all available links without filtering by scope. |
| User policy and store URLs | PARTIALLY IMPLEMENTED | lib/analysis/models.dart isValid:19–48 and A:71–87 support submission. UI policy_source_screen.dart:11–47 exposes automatic and fallback paste only. Edge:125–128 enforces HTTPS and rejects userinfo. Flutter allows HTTP for policy URLs. |
| Pasted text | PARTIALLY IMPLEMENTED | UI policy_source_screen.dart:40–47, A:66–74, Edge:75,154–156. Text works after missing links. No general override for bad links. |
| Structured JSON | IMPLEMENTED | Edge envelope:56–57 and parse:180–184, Contract normalizeAnalysisPositions:15–29 and validateAnalysis:31–69. Ajv checks schema, followed by ordered positions, evidence references and status rules. Summary, sections, concerns, evidence, guidance and issues decode in A:98–177. docs/policylens-analysis.schema.json and supabase/functions/_shared/analysis.schema.json were byte-identical. |
| Original quotations | IMPLEMENTED | Contract:43–56 requires one nonblank exact substring per concern with unique valid indices. UI concern_clause_details_screen.dart:57–64 displays excerpt and location. This applies to Edge output only. |
| Publisher authenticity, location and meaning | NOT IMPLEMENTED | Edge:56,106–112,134–140 leaves verified false and version/publication null. Contract:43–56 checks the full joined string, including generated headings. It cannot establish publisher, correct document, location or whether the quote supports the claim. |
| Error and partial results | PARTIALLY IMPLEMENTED | Edge failure:7–15,31–34,184–195, Contract:57–69, Fields:3–23, Store:45–49 and UI analysis_report_screen.dart:43–52. Partial issues render. Missing documents do not force partial. Persistence failure discards the usable result. |
| Automatic persistence | IMPLEMENTED | Edge:50–51,185–191 invokes store_policy_analysis for identified users on success or partial, before Save. Store:19–49 writes parent, children, evidence and issues in one RPC. Guests receive no ID. |
| Bookmark, remove, retrieve | PARTIALLY IMPLEMENTED | S saveReport/removeReport/savedReports:39–93 and reconstruction:104–138, VM save/openSaved/removeSaved:341–407. Upsert ignores duplicate IDs. Removal deletes the bookmark only. History collapses distinct IDs. No general unsaved history reader found. |
| User-scoped analysis cache | NOT IMPLEMENTED | VM:50–65,373–389 holds saved snapshots. A:16–36 caches public policy links. Neither A analyze:40–88 nor Edge:58–187 looks up previous results before generation. |
| Cache expiry and invalidation | NOT IMPLEMENTED | A preloadPolicies:16–36 memoizes a startup future without TTL or refresh. VM:424–435 clears saved entries on logout. No result TTL, source change detection or prompt/model version keys. |
| Duplicate and concurrent requests | PARTIALLY IMPLEMENTED | lib/analysis/analysis_session.dart start:14–30 ignores stale completions. VM:348–352 guards saves. Every start still calls the service. No analysis coalescing, cancellation, atomic reservation or idempotency found. |
| Per-user and guest request limits | NOT IMPLEMENTED | Edge:43–59,86–153,165–175 permits guest processing in handler logic and has no preflight budget check. Actual gateway access UNVERIFIED. |
| Global quota and concurrency protection | NOT IMPLEMENTED | Edge:38–40,95–97,168–175 reacts to upstream 429s and timeouts. Initial combined extraction catches even rate errors and may proceed to search. No shared spend ceiling, queue or circuit breaker found. |
| AI avoidance on reopen | IMPLEMENTED | VM openSaved:373–389 calls AnalysisSession.show:32–36 without invoking Edge. Reanalysis of identical input still takes the paid path. |
| Risk levels and recommendations | PARTIALLY IMPLEMENTED | Contract:9–11, lib/presentation/widgets/review_priority_badge.dart:8–17 and UI analysis_report_screen.dart:78–89 show Low/Medium/High (0/1/2) and localized guidance. UI concern_clause_details_screen.dart:22–64 adds explanation, example, precaution and evidence. No enforced impact rubric or guidance-to-evidence mapping. A:169–175 substitutes generic advice for missing guidance. |
| User comprehension and bilingual equivalence | UNVERIFIED | The screens offer an understandable sequence from concern to action, but no observed user evaluation, bilingual assessment or validated decision accuracy. Priority should communicate impact, separate from confidence and completeness. |
| Loading and progress | PARTIALLY IMPLEMENTED | VM preview/advance:274–324, lib/main.dart schedulePreview:74–87 and lib/analysis/analysis_session.dart:38–46. Stages advance every 650 ms independently of provider progress. Completion waits for a result. |
| Errors, retry and localization | PARTIALLY IMPLEMENTED | UI policy_source_screen.dart:48–end permits resubmission. A:89–94 selects English even in Arabic. VM:68–70 and UI my_analyses_screen.dart:36–45 expose raw history failure text. No tailored retry delay or recovery for provider throttling. |
| Navigation and source visibility | PARTIALLY IMPLEMENTED | VM go/back/selectTab:139–179, UI analysis_report_screen.dart:16–52, UI source_verification_screen.dart:35–38 and UI screen_support.dart:104–116. Retrieved links are shown as text. Guest, loading and custom-source tests fail. |
| Live Supabase, gateway, migrations, RLS, provider settings and catalog | UNVERIFIED | No live inspection. Repository code, Git tracking labels and SQL files cannot establish deployment parity, platform limits or runtime behavior. |

## Release risks and ordered programming backlog

The following are static findings unless linked to a failing test. Treat possible exposure as a risk, not an observed incident.

1. **P0 — Restrict privileged writes.** Store:4–17,36–39,52–53 grants authenticated execution of a security-definer function taking caller-supplied JSON. It derives the owner from auth.uid(), but checks only a UID and status before writing, subject to SQL constraints. A caller can bypass Edge validation for their own report and the RPC sets matches_submitted_text true. Unknown names enter the publicly readable catalog (Base:159), potentially publishing private custom labels. Separate custom names from catalog administration, require trusted validated writes, bind verified identity and explicitly reject anonymous identities for persistence. Do not infer arbitrary cross-owner access.
2. **P0 — Make migrations replayable.** Both 20261231001400_allow_combined_policy_source_urls.sql:1–11 and 20261231001400_combined_policy_analysis.sql:1–8 use the same version for different changes. Check applied history before assigning distinct versions or corrective migrations. Verify effective constraint names and behavior against Base:30–34. The multiline regex excludes query strings and fragments accepted by Edge:83–85,125–126. A successful extraction may fail when saved. Prefer separate typed document records. Test cleanup against referenced applications (Base:29).
3. **P0 — Protect account transitions and data retention.** VM:50–74,343–370,424–435 can repopulate cleared state if a previous account's history or save finishes late. Logout retains input, active report and name. Invalidate pending work by account/session, clear sensitive state, handle failed sign-out and auth expiry. Edge:50–51 silently treats auth lookup failures as guest. Make persistence status explicit. Explain third-party processing of URLs through Tavily and text through Gemini, automatic storage of excerpts and URLs, retention and actual deletion. Redact application names in Edge:96 and raw UI exceptions.
4. **P0 — Bound cost before provider calls.** Add atomic user, guest and shared quotas, body and URL limits before costly work, time budgets, bounded parallelism, idempotency, backoff and clear localized throttling. Edge:52–59 parses before size checks and accesses properties before the main catch, so JSON null can escape structured handling. Validate object shape and source/type combinations. Measure provider calls per job including fallback.
5. **P0 — Preserve attribution.** Edge:91–94 falls back to array position if URL matching fails. If only the second URL returns, its text can be labeled as both documents. Match by stable source identity, reject ambiguous results, record missing documents and truncation, constrain discovery to validated publisher sources, and verify excerpts against document bodies individually. Edge:98–117 can lose a good document when fallback throws. Preserve usable findings with explicit partial status.
6. **P1 — Align Flutter with the source contract.** Route automatic requests through one resolver. Today A:49–69 bypasses Edge automatic handling for store-only apps. Offer manual HTTPS and paste overrides, scope choice and accurate coverage. Align URL validation with storage. Preserve requested mode separately from effective source (Edge:67–72,187). Distinguish configuration failure from demo mode.
7. **P1 — Correct history and add controlled reuse.** S:57 orders newest first, then VM:61–65 overwrites by application and policy, leaving the oldest duplicate. VM:341–349 can block bookmarking a new revision. Key by analysis ID. Page catalog and history, remove duplicate evidence retrieval (S:51–93 selects nested evidence and fetches it again in a batch), and avoid duplicate startup reads (VM:94–101). Add owner-scoped reuse keyed by content, scope, model, schema and prompt revisions with freshness checks, explicit refresh and expiry. Keep guest data separate.
8. **P1 — Restore release checks and usability.** Resolve failures below against agreed product behavior. Add localized recovery, honest indeterminate progress, clear source limitations, reasoned impact labels and actionable guidance linked to concerns. Complete or hide password reset. Review RTL, large text and accessibility.
9. **P2 — Reconcile documentation and operations.** README.md:3–51 covers optional configuration and a live check excluded here. PROJECT_STATUS.md:165–239 is an older planning baseline. docs/DATABASE_SCHEMA.md:11–19,63–91 and docs/POLICY_ANALYSIS_CONTRACT.md:5–22,59–82 describe intended behavior. Update them for actual startup, timed stages, source modes, privileged writes, retention and rollout verification.

## Checks and remaining tests

**Flutter static analysis — IMPLEMENTED, failing.** `flutter analyze --no-pub` exited 1 after retrying under the SDK owner because sandbox Git blocked SDK inspection. Four warnings and three informational findings. A:62 has dead code and a redundant null fallback, A:120,124,131 lack braces, UI splash_screen.dart:7 has an unused local and test/widget_test.dart:4 an unused import. No analyzer errors reported.

**Flutter automated coverage — PARTIALLY IMPLEMENTED, failing.** `flutter test --no-pub -r expanded` exited 1. Repeat run ended with **20 passed, 12 failed**. Failures establish contract disagreements or harness failures. They do not establish twelve independent production defects.

| Failed checks | Count | Observed result |
|---|---:|---|
| test/analysis_test.dart:155,215 | 2 | Expected unavailable-demo and illustrative-data notices absent. |
| test/policy_flow_test.dart:69–77,94 | 6 | Five corrected inputs stayed at source with analysis error instead of loading. Preview could not find AnalysisLoadingScreen. Compare VM:287–291. |
| test/application_catalog_test.dart:50,94–end | 2 | Missing Paste policy URL action and custom source automatic where URL expected. Compare VM:227–239. |
| test/widget_test.dart:8,58–73 | 2 | Fake lacks client required at lib/main.dart:63. Guest test cannot find Get Started. Check splash timing at lib/main.dart:67–71. |

Existing coverage includes validation, mock content and async ordering (test/analysis_test.dart:32–189), navigation and category search (test/policy_flow_test.dart:11–46), session restoration and search (test/widget_test.dart:36–57,85 onward), and mocked catalog HTTP/configuration (test/supabase_service_test.dart:11–52).

**SQL coverage — PARTIALLY IMPLEMENTED, execution UNVERIFIED.** supabase/tests/ownership.sql:11–68 requires two accounts and checks evidence constraints, :74–149 exercises authenticated, anonymous-claim and anon visibility, spoofing, edits and saves, :151–159 checks cascade and rolls back. Static review only. Direct table restrictions do not test privileged RPC integrity. **Edge automated tests and full device-to-backend E2E — NOT IMPLEMENTED** in the inspected tree.

### Test order and exit criteria

1. Reproduce and classify all 12 failures. Inject a complete fake service and deterministic clock. Retain meaningful negative assertions. Require clean analysis and all Flutter tests passing.
2. Replay fresh and upgrade migrations in a disposable local database. Run ownership.sql with synthetic users. Add RPC permission, anonymous claim, cross-owner, custom-name visibility, malformed JSON, rollback, partial saves, multiline/query URL and deletion tests.
3. Stub Tavily, Gemini and auth. Cover reordered and missing results, store-only discovery, redirects, timeouts, 429, null and oversized input, long middle omissions, injected instructions, malformed bilingual JSON, duplicate positions, forged headings, wrong-document quotes and missing guidance. Assert no invalid report persists.
4. Test concurrent duplicate submissions, quota contention, expiry, refresh, account changes during requests, offline recovery and bookmark collisions. Assert provider call counts including zero on reopen and valid cache hits. Measure startup, large history and worst-case fallback latency.
5. Run device integration against isolated fixtures for signup, confirmation, restored and expired sessions, guest, search, manual and combined analysis, partial report, evidence, save, restart, removal and logout. Validate Arabic RTL, English, screen readers and small screens. Obtain bilingual reviewer judgments on meaning, attribution and practical next steps.
6. Before release, separately compare authorized deployment records with reviewed migrations and function revisions, gateway policy and effective model. Record evidence without secrets. Runtime parity remains open until checked.

## Proposed final sprint for two developers

Ten working days is a planning assumption. Reassess after the database and integrity tests. Defer release if P0 items or release checks remain open.

| Days | Developer 1 — backend and database | Developer 2 — Flutter and user flows |
|---|---|---|
| 1–2 | Reconcile SQL history, build isolated replay and RPC authorization tests. | Reproduce failures, repair test doubles, agree on demo and source behavior. |
| 3–5 | Restrict writes, isolate custom labels, add quotas and deduplication. | Guard account transitions, clear private state, key bookmarks by ID, restore source controls. |
| 6–8 | Fix document matching and partial responses, add provider fixtures and scoped reuse. | Integrate coverage and retry states, localization, guidance and history pagination. |
| 9–10 | Verify migrations, isolation, concurrency and provider counts. | Run device flows, accessibility and bilingual review, close analyzer and test failures. |

Both developers should agree on the request, source identity, error and retention contract on day one. Cross-review privileged writes and account transitions, then jointly record release evidence and unresolved deployment checks. Prioritize correctness and quota protection over shipping a new cache if time runs short.
