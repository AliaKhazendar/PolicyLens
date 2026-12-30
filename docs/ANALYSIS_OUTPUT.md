# Analysis output and storage contract

**Research and design proposal pending team approval**

This contract accompanies the [bilingual prompt](ANALYSIS_PROMPT.md). It preserves the [existing schema](DATABASE_SCHEMA.md) and [cache proposal](ANALYSIS_PIPELINE.md). Examples use a fictional segment S1 containing only “We retain logs for 30 days.”

## Model output

The model may supply only the fields below. All shown fields are required for their variant. A localized value contains nonblank strings `en` and `ar`. Each citation has one segment ID and one verbatim excerpt.

```json
{
  "outcome": "success",
  "report": {
    "summary": [
      {
        "body": {"en":"Logs are kept for 30 days.","ar":"تُحفظ السجلات لمدة 30 يومًا."},
        "citation": {"segment_id":"S1","excerpt":"We retain logs for 30 days."}
      }
    ],
    "sections": [
      {
        "title": {"en":"Retention","ar":"الاحتفاظ بالبيانات"},
        "body": {"en":"The stated log retention period is 30 days.","ar":"مدة الاحتفاظ بالسجلات المذكورة هي 30 يومًا."},
        "citation": {"segment_id":"S1","excerpt":"We retain logs for 30 days."}
      }
    ],
    "concerns": [
      {
        "priority": 1,
        "title": {"en":"Log retention","ar":"الاحتفاظ بالسجلات"},
        "explanation": {"en":"Logs remain stored for 30 days.","ar":"تبقى السجلات محفوظة لمدة 30 يومًا."},
        "example": {"en":"For example, a log could still exist a week later.","ar":"مثلًا، قد يظل السجل موجودًا بعد أسبوع."},
        "precaution": {"en":"Ask what the logs contain.","ar":"استفسر عما تحتويه السجلات."},
        "evidence": {
          "citation": {"segment_id":"S1","excerpt":"We retain logs for 30 days."},
          "wording": {"en":"The clause specifies 30 days.","ar":"يحدد البند مدة 30 يومًا."}
        }
      }
    ],
    "guidance": {"en":"Consider whether this period suits you.","ar":"فكّر فيما إذا كانت هذه المدة تناسبك."}
  }
}
```

Require at least one summary item, one guidance value and exactly one evidence object per concern. Sections and concerns may be empty. Priority is an integer from 0 to 2. No additional fields are allowed.

A partial result uses the same report shape and adds a required reason from `excerpt_only`, `truncated` or `conflicting_clauses`. Return only supported findings.

```json
{
  "outcome": "partial",
  "reason": "excerpt_only",
  "report": {
    "summary": [{
      "body": {"en":"This excerpt specifies 30 days for logs.","ar":"يحدد هذا المقتطف مدة 30 يومًا للسجلات."},
      "citation": {"segment_id":"S1","excerpt":"We retain logs for 30 days."}
    }],
    "sections": [],
    "concerns": [],
    "guidance": {"en":"Review the full policy.","ar":"راجع السياسة كاملة."}
  }
}
```

An error has no report. Allowed model codes are `insufficient_evidence`, `wrong_document` and `unreadable_source`.

```json
{"outcome":"error","code":"insufficient_evidence"}
```

## Trusted backend response

The backend validates the candidate and constructs a separate client envelope. The following examples abbreviate the report by returning a reference for success. A partial response carries the validated partial report inline because it has no retrievable completed row.

```json
{
  "outcome":"success",
  "analysis_id":"12345678-1234-4123-8123-123456789abc",
  "source_type":"url",
  "verified":true,
  "cache_hit":true
}
```

Resolve the reference under owner RLS to return the stored bilingual report. A fresh success uses the same shape with `cache_hit` false. Partial uses the partial object above with a backend-approved reason and a visible localized limitation. Never expose raw provider errors. Map failures to allowlisted codes and determine retryability server-side.

```json
{"outcome":"error","code":"provider_unavailable","retryable":true}
```

| Outcome | Persistence and cache behavior |
| --- | --- |
| Success | Validate all claims and both languages. Commit children and transition the reserved parent to `complete` atomically. On a cache hit read the existing record without writes. |
| Partial | Proposed transient display only. No child writes, bookmark or cache entry. Close any reserved row as `failed` because the schema has no partial status. |
| Error | No report. Fail any active reservation owned by this operation. Preflight failures create no row. Never overwrite prior results. |

## Mapping to Supabase

The backend assigns every parent and child ID, derives zero-based positions from array order and validates ownership before reads and writes. Localized values map to paired columns ending in `_en` and `_ar`.

| Input or trusted value | Destination |
| --- | --- |
| Verified session, catalog selection, validated request | `analyses.user_id`, `application_id`, `policy_type`, `requested_source`, `language` |
| Backend and database lifecycle | `analyses.id`, `source_type`, `source_url`, `verified`, `status`, `created_at`, `updated_at`. Derive demo status from the actual source. |
| `summary[].body` | `analysis_summary.body_en/ar` by position |
| `sections[].title` and `body` | `report_sections.title_en/ar` and `body_en/ar` by position |
| `concerns[]` | `privacy_concerns.priority` and localized `title`, `explanation`, `example`, `precaution` by position |
| `concerns[].evidence` | `policy_evidence.concern_position` equals parent concern position. Copy validated `citation.excerpt` to `original_excerpt` and localized `wording` to `wording_en/ar`. |
| Backend span and origin checks | Derive `policy_evidence.source_location` from the resolved segment. Set `matches_submitted_text` only for confirmed pasted matches. Set `verified` only for an exact official match under a verified parent. Omit generated `requires_verified_source`. |
| `guidance` | One `decision_guidance.message_en/ar` pair per analysis |
| Explicit owner save | `saved_reports.analysis_id` and database timestamp, independent of generation |

Summary and section citations are validation-only in this proposal. The existing tables have no columns for them. Cache hits reconstruct persisted fields only. Cache flags, partial reasons and error codes are response-only. The fingerprint described in the pipeline remains proposed. Team decisions remain on retaining additional citations, partial display versus rejection, and inline versus reference-based delivery of successful reports.
