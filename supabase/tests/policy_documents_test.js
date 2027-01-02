import schema from "../functions/_shared/analysis.schema.json" with { type: "json" };
import { guardedProviderFetch } from "../functions/_shared/provider_guard.js";
import { applyCoverage, bindEvidence, matchDocuments, modelSchema, prepareDocuments, retrievePolicies } from "../functions/_shared/policy_documents.js";

const privacy = { type: "privacy", url: "https://example.invalid/privacy" };
const terms = { type: "terms", url: "https://example.invalid/terms" };
const links = [privacy, terms];
const p = { url: privacy.url, raw_content: "Privacy Policy\nWe store email." };
const t = { url: terms.url, raw_content: "Terms of Service\nFees are final." };
const docs = prepareDocuments(matchDocuments(links, [p, t]));

function check(condition) {
  if (!condition) throw new Error("Unexpected document or evidence result");
}

async function rejects(action, expected = "INVALID_MODEL_OUTPUT") {
  try {
    await action();
  } catch (error) {
    if (error.message === expected) return;
    throw error;
  }
  throw new Error("Expected rejection: " + expected);
}

function report(type, quote, reference = type) {
  return {
    status: "success", issues: [],
    analysis_summary: [{ position: 0, body_en: "Review", body_ar: "راجع" }],
    report_sections: [{ position: 0, title_en: "Findings", title_ar: "النتائج", body_en: "Review", body_ar: "راجع" }],
    privacy_concerns: [{
      document_type: type, position: 0, priority: 1, title_en: "Review", title_ar: "راجع",
      explanation_en: "Review", explanation_ar: "راجع", example_en: "Review", example_ar: "راجع",
      precaution_en: "Review", precaution_ar: "راجع",
    }],
    policy_evidence: [{ concern_position: 0, source_location: reference, original_excerpt: quote,
      wording_en: "Review", wording_ar: "راجع" }],
    decision_guidance: { message_en: "Review", message_ar: "راجع" },
  };
}

Deno.test("reordered extraction maps each body by URL", () => {
  const found = matchDocuments(links, [t, p]);
  check(found.length === 2 && found[0].text === p.raw_content && found[1].text === t.raw_content);
});

Deno.test("missing first result never duplicates the second", () => {
  const found = matchDocuments(links, [t]);
  check(found.length === 1 && found[0].type === "terms" && found[0].url === terms.url);
});

Deno.test("unknown, missing, redirected and ambiguous result URLs are excluded", () => {
  for (const rows of [[{raw_content: "Policy"}], [t], [p,p], [{...p,url:p.url+"?other"}]]) {
    check(matchDocuments([privacy], rows).length === 0);
  }
});

Deno.test("reject conflicting type labels and duplicate link identities", async () => {
  check(matchDocuments([privacy], [{...p, raw_content: t.raw_content}]).length === 0);
  await rejects(() => retrievePolicies("both", [privacy, {...terms,url:privacy.url}]), "INVALID_SOURCE");
  await rejects(() => retrievePolicies("both", [privacy, {...terms,type:"privacy"}]), "INVALID_SOURCE");
});

Deno.test("privacy-only request excludes terms even if both are supplied", async () => {
  const found = await retrievePolicies("privacy", links, async urls => {
    check(urls.length === 1 && urls[0] === p.url);
    return {results: [t,p]};
  }, () => null);
  check(found.length === 1 && found[0].type === "privacy");
});

Deno.test("identical bodies at different URLs cannot count as two policies", async () => {
  const results = links.map(link => ({url:link.url,raw_content:"Same untyped body"}));
  await rejects(() => retrievePolicies("both", links, async () => ({results}), () => null),
    "SOURCE_UNRELATED");
});

Deno.test("unmatched fallback URL cannot be reported as the missing document", async () => {
  const other = "https://example.invalid/other-terms";
  const found = await retrievePolicies("both", [privacy],
    async () => ({results:[p,t]}), async () => other);
  check(found.length === 1 && found[0].url === privacy.url);
});

Deno.test("successful recovery still reserves each call and restores full coverage", async () => {
  const reservations = [];
  const guarded = guardedProviderFetch("fixture", async (_, first) => {
    reservations.push(first);
    return {data:"OK"};
  }, async path => ({status:200, results:path === "initial" ? [p] : [t]}));
  const found = await retrievePolicies("both", [privacy],
    urls => guarded(urls[0] === p.url ? "initial" : "fallback", {}),
    async () => {
      await guarded("search", {});
      return t.url;
    });
  check(JSON.stringify(reservations) === "[true,false,false]");
  const a = report("privacy", "We store email.");
  applyCoverage(a, "both", prepareDocuments(found));
  check(a.status === "success" && a.issues.length === 0);
});

Deno.test("model-only reference is removed and location is derived from the matched source", () => {
  const internal = modelSchema(schema, docs);
  check(internal.properties.privacy_concerns.items.required.includes("document_type"));
  check(!schema.properties.privacy_concerns.items.required.includes("document_type"));
  const a = report("terms", "Fees are final.");
  bindEvidence(a, docs);
  applyCoverage(a, "both", docs);
  check(a.status === "success" && a.issues.length === 0);
  check(!("document_type" in a.privacy_concerns[0]));
  const location = a.policy_evidence[0].source_location;
  check(location.includes("Line 2") && location.endsWith(t.url) && !location.includes(p.url));
});

Deno.test("reject cross-document excerpt, mismatched reference and absent source", async () => {
  await rejects(() => bindEvidence(report("privacy", "Fees are final."), docs));
  await rejects(() => bindEvidence(report("privacy", "Fees are final.", "terms"), docs));
  await rejects(() => bindEvidence(report("terms", "Fees are final."), [docs[0]]));
  await rejects(() => bindEvidence(report("privacy", "We store email.", "https://fake.invalid"), docs));
});

Deno.test("reject invented wording, blank quotes and generated metadata", async () => {
  for (const quote of ["We never store email.", "  ", privacy.url, "=== PRIVACY POLICY"]) {
    await rejects(() => bindEvidence(report("privacy", quote), docs));
  }
});

Deno.test("a failed store fallback preserves terms as bilingual partial findings", async () => {
  const found = await retrievePolicies("both", links, async () => ({ results: [t] }),
    async () => { throw new Error("FETCH_FAILED"); });
  const sources = prepareDocuments(found);
  const a = report("terms", "Fees are final.");
  bindEvidence(a, sources);
  applyCoverage(a, "both", sources);
  check(a.status === "partial" && a.issues[0].code === "POLICY_NOT_FOUND");
  check(a.issues[0].message_en.includes("Privacy Policy") && a.issues[0].message_ar.includes("الخصوصية"));
  check(a.policy_evidence[0].source_location.endsWith(t.url) && a.privacy_concerns.length === 1);
});

Deno.test("store-only discovery continues after one ordinary failure", async () => {
  const found = await retrievePolicies("both", [], async () => ({results:[p,t]}),
    async type => {
      if (type === "privacy") throw new Error("FETCH_FAILED");
      return t.url;
    });
  check(found.length === 1 && found[0].type === "terms" && found[0].text === t.raw_content);
});

Deno.test("fallback cannot reuse the other URL and existing partial issues survive", async () => {
  const found = await retrievePolicies("both", links, async () => ({results:[p]}), () => p.url);
  const a = report("privacy", "We store email.");
  a.status = "partial";
  a.issues.push({code:"INSUFFICIENT_POLICY",message_en:"Limited",message_ar:"محدود"});
  applyCoverage(a, "both", prepareDocuments(found));
  check(found.length === 1 && a.status === "partial" && a.issues.length === 2);
  check(a.issues[1].message_en.includes("Terms of Service"));
});

Deno.test("throttling and quota failures stop discovery even with usable text", async () => {
  for (const code of ["USER_LIMIT","SHARED_LIMIT","RATE_LIMITED","QUOTA_UNAVAILABLE"]) {
    let attempts = 0;
    await rejects(() => retrievePolicies("both", links, async () => ({results:[p]}),
      () => { attempts++; throw new Error(code); }), code);
    check(attempts === 1);
  }
});

Deno.test("truncated source is partial and neither omitted text nor a stitched quote is accepted", async () => {
  const source = prepareDocuments([{...privacy,text:"A".repeat(42000)+"omitted"+"B".repeat(18000)}]);
  const a = report("privacy", "AAA");
  bindEvidence(a, source);
  applyCoverage(a, "privacy", source);
  check(a.status === "partial" && a.issues[0].code === "INSUFFICIENT_POLICY");
  await rejects(() => bindEvidence(report("privacy", "omitted"), source));
  await rejects(() => bindEvidence(report("privacy", "AAABBB"), source));
});

Deno.test("pasted text has no invented URL, and single-source both coverage stays partial", () => {
  const source = prepareDocuments([{type:"submitted",url:null,text:"We store email."}]);
  const a = report("submitted", "We store email.");
  bindEvidence(a, source);
  applyCoverage(a, "both", source);
  check(a.status === "partial" && !a.policy_evidence[0].source_location.includes("http"));
});
