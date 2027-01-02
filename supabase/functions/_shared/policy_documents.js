import { isThrottle } from "./provider_guard.js";

const labels = {
  privacy: ["Privacy Policy", "سياسة الخصوصية"],
  terms: ["Terms of Service", "شروط الخدمة"],
  submitted: ["Submitted document", "المستند المقدّم"],
};

export function requestedTypes(scope) {
  return scope === "both" ? ["privacy", "terms"] : [scope];
}

// Discovery hints can disqualify an inconsistent candidate, never verify a publisher.
export function policyHint(value) {
  const privacy = /\bprivacy\b|سياسة الخصوصية/i.test(value);
  const terms = /\bterms\b|\btos\b|user[- ]agreement|شروط (الخدمة|الاستخدام)/i.test(value);
  return privacy && terms ? "ambiguous" : privacy ? "privacy" : terms ? "terms" : null;
}

export function matchDocuments(links, results) {
  if (!Array.isArray(results)) return [];
  const documents = [];
  for (const link of links) {
    const matches = results.filter(row => row?.url === link.url);
    if (matches.length !== 1) continue;
    const { url, raw_content: text } = matches[0];
    if (typeof text !== "string" || !text.trim()) continue;
    if (link.type !== "submitted") {
      const path = url.split(/[?#]/)[0].replace(/^https:\/\/[^/]+/i, "");
      const heading = text.trimStart().split(/\r?\n/, 1)[0];
      const hints = [policyHint(path), heading.length <= 100 && policyHint(heading)];
      if (hints.some(hint => hint && hint !== link.type)) continue;
    }
    documents.push({ type: link.type, url, text });
  }
  return documents;
}

// Direct links and store discovery share the same extraction and attribution rules.
export async function retrievePolicies(scope, links, extract, discover) {
  const wanted = requestedTypes(scope);
  if (new Set(links.map(link => link.type)).size !== links.length ||
      new Set(links.map(link => link.url)).size !== links.length) {
    throw new Error("INVALID_SOURCE");
  }
  const selected = links.filter(link => wanted.includes(link.type));
  const documents = [];
  async function attempt(load) {
    try {
      const batch = await load();
      if (!batch.length) return;
      const result = await extract(batch.map(item => item.url));
      documents.push(...matchDocuments(batch, result?.results));
    } catch (error) {
      if (isThrottle(error?.message) || error?.message === "QUOTA_UNAVAILABLE" ||
          error?.message === "AUTH_REQUIRED") throw error;
      // An unavailable document must not discard a different usable document.
    }
  }
  await attempt(async () => selected);
  for (const type of wanted) {
    if (documents.some(doc => doc.type === type)) continue;
    await attempt(async () => {
      const url = await discover(type);
      if (!url || documents.some(doc => doc.url === url) ||
          links.some(link => link.type !== type && link.url === url)) return [];
      return [{ type, url }];
    });
  }
  if (documents.length === 2 && documents[0].text.trim() === documents[1].text.trim()) {
    throw new Error("SOURCE_UNRELATED");
  }
  return documents;
}

// Separate chunks prevent a quotation spanning a gap or a generated boundary.
export function prepareDocuments(documents) {
  const budget = documents.length > 1 ? 30000 : 60000;
  return documents.map(({ type, url, text }) => ({
    type, url, text,
    chunks: text.length > budget
      ? [text.slice(0, budget * 0.7), text.slice(-budget * 0.3)]
      : [text],
  }));
}

// These attribution constraints apply only to the Gemini response. The public
// contract still exposes the original concern fields and a string location.
export function modelSchema(schema, documents) {
  const copy = JSON.parse(JSON.stringify(schema));
  const reference = { type: "string", enum: documents.map(doc => doc.type) };
  const concerns = copy.properties.privacy_concerns.items;
  concerns.properties.document_type = reference;
  concerns.required.push("document_type");
  copy.properties.policy_evidence.items.properties.source_location = reference;
  return copy;
}

export function bindEvidence(analysis, documents) {
  const types = analysis.privacy_concerns.map(concern => {
    const type = concern.document_type;
    delete concern.document_type;
    return type;
  });
  for (const evidence of analysis.policy_evidence) {
    const type = types[evidence.concern_position];
    const doc = documents.find(item => item.type === type);
    const quote = evidence.original_excerpt;
    if (!doc || evidence.source_location !== type || typeof quote !== "string" ||
        !quote.trim() || !doc.chunks.some(chunk => chunk.includes(quote))) {
      throw new Error("INVALID_MODEL_OUTPUT");
    }
    const offset = doc.text.indexOf(quote);
    if (offset < 0) throw new Error("INVALID_MODEL_OUTPUT");
    const line = doc.text.slice(0, offset).split("\n").length;
    const location = [labels[type].join(" / "), "Line " + line + " / السطر " + line];
    if (doc.url) location.push(doc.url);
    evidence.source_location = location.join(" · ");
  }
}

export function applyCoverage(analysis, scope, documents) {
  if (analysis.status !== "success" && analysis.status !== "partial") return;
  const add = (code, message_en, message_ar) => {
    analysis.status = "partial";
    analysis.issues.push({ code, message_en, message_ar });
  };
  if (documents.some(doc => doc.type === "submitted")) {
    add("INSUFFICIENT_POLICY", "A single source was supplied. Coverage of both policies could not be established.",
      "تم تقديم مصدر واحد. تعذر تأكيد تغطية الوثيقتين.");
  } else {
    for (const type of requestedTypes(scope)) {
      if (!documents.some(doc => doc.type === type)) {
        add("POLICY_NOT_FOUND", labels[type][0] + " was unavailable and was not analyzed.",
          "تعذر الحصول على " + labels[type][1] + " ولم يتم تحليلها.");
      }
    }
  }
  for (const doc of documents) {
    if (doc.chunks.length > 1) {
      add("INSUFFICIENT_POLICY", "Only excerpts were analyzed for " + labels[doc.type][0] + ".",
        "اقتصر التحليل على مقتطفات من " + labels[doc.type][1] + ".");
    }
  }
}
