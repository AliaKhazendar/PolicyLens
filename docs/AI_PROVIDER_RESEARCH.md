# PolicyLens provider research

**Research and design proposal pending team approval** · Public documentation reviewed 30 December 2026. No account quotas inspected or benchmarks run.

## Proposed free-tier trial

Evaluate **Gemini 3.8 Flash** (`gemini-3.8-flash`) for a single Arabic and English report and **Tavily Basic Search** for discovering public policy URLs when the catalog lacks a trusted link. Limit the trial to public documents cleared of personal information and synthetic fixtures. No provider is approved for private submissions.

Use an existing approved URL first. Send Tavily only a public application name, publisher domain if known and policy type. Never include pasted text, user IDs, private links or tokens. Treat results as candidates. The backend must confirm publisher ownership, document type, locale and version, validate redirects and retrieve the actual document. A search snippet cannot support a finding. Stop on ambiguous provenance. Review Tavily query retention and contractual terms before deployment.

Apply the existing [cache and reservation design](ANALYSIS_PIPELINE.md) before generation. Discovery and source revalidation can still cost credits on a cache hit. Only send necessary document segments to the selected model. Use the [same prompt](ANALYSIS_PROMPT.md) and [validation contract](ANALYSIS_OUTPUT.md) for every candidate. Never silently switch providers or enable billing on quota exhaustion.

## Comparison

| Candidate | Why evaluate it | Budget limits | Data handling |
| --- | --- | --- | --- |
| Gemini 3.8 Flash | Proposed baseline for bilingual generation and evidence selection | [Standard pricing](https://ai.google.dev/gemini-api/docs/pricing#gemini-3.8-flash) lists free input and output subject to [project limits](https://ai.google.dev/gemini-api/docs/rate-limits). Paid USD per million input/output tokens is $0.75/$3.75 through Dec 31, 2026 and $1.50/$7.50 from Jan 1, 2027. Output includes thinking tokens. | [Google terms](https://ai.google.dev/gemini-api/terms) allow product improvement and human review under unpaid terms. Exclude sensitive, confidential and personal data. Check eligibility and audience restrictions, including paid-only client availability for users in the EEA, Switzerland and UK. |
| GroqCloud | Latency comparison. Select and pin a [hosted model](https://console.groq.com/docs/models) with adequate context and structured output support. | [Free limits](https://console.groq.com/docs/rate-limits) vary by model, requests and tokens. Long documents can exhaust token quotas first. Price the selected model separately. | [Groq data policy](https://console.groq.com/docs/your-data) describes default inference content non-retention, retained usage metadata and exceptions including temporary logs and stateful features. |
| OpenAI API | Quality and schema adherence comparison using a pinned small model | Budget for [metered input, output and optional tools](https://platform.openai.com/pricing/). Assume no recurring free allowance. | [API data controls](https://platform.openai.com/docs/guides/your-data) exclude training by default unless opted in. Default abuse logs may persist up to 30 days. Check endpoint state retention separately. |

[Tavily pricing](https://docs.tavily.com/documentation/api-credits) lists 1,000 free monthly credits. Basic search costs one credit and advanced costs two. Two basic searches per discovery allow at most 500 discoveries before other usage. Extraction and retries can consume additional credits. Track both providers' budgets separately and stop at the approved cap.

## Benchmark pending

Freeze identical public and synthetic inputs across models. Cover English, Arabic and mixed-language privacy policies and terms, long documents, exceptions, missing clauses, conflicting dates and embedded instructions. Have bilingual reviewers label expected claims, exact spans and unsupported inferences before running trials.

Measure valid JSON on first attempt, exact quote match, claim support, missed material clauses, translation parity, correct abstention, p50/p95 latency, throttling, tokens and total cost per accepted report including retries. Score discovery separately by correct publisher and document version. Reject fabricated evidence and privacy leaks. The team must approve model snapshots, test size, quality thresholds, cost ceiling and private-data handling before selection.
