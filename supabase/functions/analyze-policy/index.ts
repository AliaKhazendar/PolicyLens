import { createClient } from "npm:@supabase/supabase-js@2";
import schema from "../_shared/analysis.schema.json" with { type: "json" };
import { normalizeAnalysisPositions, systemPrompt, validateAnalysis } from "../_shared/policy_analysis_contract.ts";
import { guardedProviderFetch, isThrottle, verifiedOwner } from "../_shared/provider_guard.js";
import { matchDocuments, modelSchema, policyHint, prepareDocuments, requestedTypes, retrievePolicies } from "../_shared/policy_documents.js";

const cors = { "Access-Control-Allow-Origin": "*", "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info" };
const json = (value: unknown, status = 200) => new Response(JSON.stringify(value), { status, headers: { ...cors, "Content-Type": "application/json" } });
const messages: Record<string, [string,string]> = {
 INVALID_SOURCE: ["Invalid source.", "المصدر غير صالح."],
 SOURCE_UNRELATED: ["The documents could not be distinguished.", "تعذر التمييز بين الوثيقتين."],
 POLICY_NOT_FOUND: ["No matching policy was found.", "لم يتم العثور على سياسة مطابقة."],
 FETCH_FAILED: ["Could not retrieve the policy.", "تعذر جلب السياسة."],
 EMPTY_POLICY: ["No usable policy text was found.", "لم يتم العثور على نص صالح."],
 ANALYSIS_FAILED: ["Analysis could not be completed.", "تعذر إكمال التحليل."],
 INVALID_MODEL_OUTPUT: ["The model response could not be validated.", "تعذر التحقق من استجابة النموذج."],
 AUTH_REQUIRED: ["Sign in to analyze a policy.", "سجّل الدخول لتحليل السياسة."],
 USER_LIMIT: ["You reached your daily analysis limit. Try again after 00:00 UTC.", "بلغت حد التحليلات اليومي. حاول مجددًا بعد الساعة 00:00 بالتوقيت العالمي."],
 SHARED_LIMIT: ["The shared daily provider quota is exhausted. Try again after 00:00 UTC.", "نفدت الحصة اليومية المشتركة لمزوّدي الخدمة. حاول مجددًا بعد الساعة 00:00 بالتوقيت العالمي."],
 QUOTA_UNAVAILABLE: ["Could not check the analysis quota. Try again later.", "تعذر التحقق من حصة التحليل. حاول لاحقًا."],
 RATE_LIMITED: ["The provider is limiting requests. Try again later.", "يحدّ مزوّد الخدمة من الطلبات حاليًا. حاول لاحقًا."]
};
function policyUrl(value: unknown): URL {
 if (typeof value !== "string" || /\s/.test(value)) throw new Error("INVALID_SOURCE");
 let url: URL;
 try { url = new URL(value); } catch { throw new Error("INVALID_SOURCE"); }
 if (url.protocol !== "https:" || url.username || url.password) throw new Error("INVALID_SOURCE");
 return url;
}
function failure(code: string) {
 const [message_en,message_ar] = messages[code] ?? messages.ANALYSIS_FAILED;
 const issueCode = isThrottle(code) ? "RATE_LIMITED" : code === "QUOTA_UNAVAILABLE" ? "ANALYSIS_FAILED" : code;
 return { status:"error", analysis_summary:[], report_sections:[], privacy_concerns:[], policy_evidence:[], decision_guidance:null, issues:[{code:issueCode,message_en,message_ar}] };
}
async function callTavily(providerFetch: ReturnType<typeof guardedProviderFetch>, path: string, body: unknown) {
 const key = Deno.env.get("TAVILY_API_KEY");
 if (!key) throw new Error("FETCH_FAILED");
 const r = await providerFetch("https://api.tavily.com/"+path, {method:"POST", headers:{"Authorization":"Bearer "+key,"Content-Type":"application/json"},body:JSON.stringify(body), signal:AbortSignal.timeout(30000)});
 if (!r.ok) throw new Error("FETCH_FAILED");
 return await r.json();
}
Deno.serve(async req => {
 if (req.method === "OPTIONS") return new Response("ok",{headers:cors});
 if (req.method !== "POST") return json({error:"Method not allowed"},405);
 const auth = req.headers.get("Authorization") ?? "";
 const url = Deno.env.get("SUPABASE_URL")!;
 const anon = Deno.env.get("SUPABASE_ANON_KEY")!;
 const client = createClient(url,anon,{global:{headers:{Authorization:auth}}});
 const owner = await verifiedOwner(auth, (token: string) => client.auth.getUser(token));
 if (!owner) return json({analysis:failure("AUTH_REQUIRED")},401);
 const backendKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
 if (!backendKey) return json({analysis:failure("QUOTA_UNAVAILABLE")},503);
 // Never forward the caller's Authorization header to this client.
 const backend = createClient(url, backendKey, {auth:{persistSession:false,autoRefreshToken:false}});
 const providerFetch = guardedProviderFetch(owner, (id: string, first: boolean) =>
   backend.rpc("reserve_policy_call", {p_user_id:id, p_first_call:first}), fetch);
 const tavily = (path: string, body: unknown) => callTavily(providerFetch, path, body);
 let b: any;
 try { b = await req.json(); } catch { return json({error:"Invalid JSON"},400); }
 if (!b || typeof b !== "object" || Array.isArray(b)) return json({error:"Invalid JSON"},400);
 const app = String(b.application ?? "").trim(), type = b.policy_type;
 let requested = b.source_type;
 const doc = {source_type:requested === "store" || requested === "automatic" || requested === "combined" ? "url" : requested, url:null as string|null, urls:[] as string[], verified:false, version:null, published_at:null, retrieved_at:null as string|null};
 const envelope = (analysis:unknown, id?:string) => ({id,application:app,policy_type:type,requested_source:requested,source_document:doc,analysis});
 try {
  if (!app || app.length > 200 || !["privacy","terms","both"].includes(type) || !["automatic","combined","text","url","store"].includes(requested)) throw new Error("INVALID_SOURCE");
  const wanted = requestedTypes(type);
  const singleType = type === "both" ? "submitted" : type;
  let target = requested === "automatic" ? "" : String(b.source_url ?? "");
  if (requested === "automatic") {
    const columns = type === "both" ? ["privacy_policy_url","terms_url"] : [type === "privacy" ? "privacy_policy_url" : "terms_url"];
    const {data: catalogRow, error: catalogError} = await client.from("applications").select([...columns,"app_store_url","google_play_url"].join(",")).eq("name_en", app).maybeSingle();
    if (catalogError) throw new Error("FETCH_FAILED");
    const links = columns.map((column:string) => ({type:column === "privacy_policy_url" ? "privacy" : "terms", url:catalogRow?.[column]})).filter((x:any) => typeof x.url === "string" && x.url.trim());
    if (links.length) { requested = "combined"; b.source_urls = links; }
    else if (catalogRow?.app_store_url || catalogRow?.google_play_url) {
      requested = "store";
      target = String(catalogRow.app_store_url || catalogRow.google_play_url);
    }
    else if (String(b.policy_text ?? "").trim()) requested = "text";
    else throw new Error("POLICY_NOT_FOUND");
  }

  const extract = (urls: string[]) => tavily("extract", {urls, format:"text"});
  let sources: {type:string; url:string|null; text:string}[];
  if (requested === "text") {
    const text = String(b.policy_text ?? "");
    sources = text.trim() ? [{type:singleType, url:null, text}] : [];
    doc.source_type = "text";
  } else if (requested === "url") {
    policyUrl(target);
    const extracted = await extract([target]);
    sources = matchDocuments([{type:singleType,url:target}], extracted.results);
  } else {
    const links: {type:string; url:string}[] = [];
    let storeUrl: string | undefined;
    if (requested === "combined") {
      const raw = b.source_urls;
      const entries = Array.isArray(raw) ? raw : Object.entries(raw ?? {}).map(([type,url]) => ({type,url}));
      if (!entries.length || entries.length > 2) throw new Error("INVALID_SOURCE");
      for (const item of entries) {
        if (!item || !["privacy","terms"].includes(item.type)) throw new Error("INVALID_SOURCE");
        // A missing or unusable second link must not suppress the first.
        try { policyUrl(item.url); } catch { continue; }
        links.push({type:item.type,url:item.url});
      }
      if (!links.some(link => wanted.includes(link.type))) throw new Error("INVALID_SOURCE");
    } else {
      if (!["apps.apple.com","play.google.com"].includes(policyUrl(target).hostname)) throw new Error("INVALID_SOURCE");
      storeUrl = target;
    }
    const discover = async (missing: string) => {
      if (storeUrl === undefined) {
        const {data:row} = await client.from("applications").select("app_store_url,google_play_url")
          .eq("name_en",app).maybeSingle();
        storeUrl = row?.app_store_url || row?.google_play_url || "";
      }
      if (!storeUrl || !["apps.apple.com","play.google.com"].includes(policyUrl(storeUrl).hostname)) return null;
      const term = missing === "terms" ? "terms of service" : "privacy policy";
      const found = await tavily("search",{query:app+" official "+term+" app listing "+storeUrl,max_results:8});
      const candidate = (found.results ?? []).find((r:any) => {
        try {
          const url = policyUrl(r.url);
          const title = String(r.title ?? "");
          return !["apps.apple.com","play.google.com"].includes(url.hostname) &&
            title.toLowerCase().includes(app.toLowerCase()) &&
            policyHint(title + " " + url.pathname) === missing;
        } catch { return false; }
      });
      return candidate?.url ?? null;
    };
    sources = await retrievePolicies(type, links, extract, discover);
  }
  if (!sources.length) throw new Error(requested === "store" ? "POLICY_NOT_FOUND" : "EMPTY_POLICY");
  if (sources.reduce((sum,d) => sum + d.text.length,0) > 500000) throw new Error("ANALYSIS_FAILED");
  doc.urls = sources.flatMap(d => d.url ? [d.url] : []);
  doc.url = doc.urls.join("\n") || null;
  doc.retrieved_at = new Date().toISOString();
  const documents = prepareDocuments(sources);
  const modelSource = documents.map(({type,chunks}: {type:string;chunks:string[]}) => ({
    document_type:type, excerpts:chunks, truncated:chunks.length > 1,
  }));
  const key = Deno.env.get("GEMINI_API_KEY");
  if (!key) throw new Error("ANALYSIS_FAILED");
  const model = Deno.env.get("GEMINI_MODEL") ?? "gemini-3.5-flash-lite";
  const generationStarted = Date.now();
  let response: Response;
  try {
   response = await providerFetch("https://generativelanguage.googleapis.com/v1beta/models/"+encodeURIComponent(model)+":generateContent",{
    method:"POST",headers:{"x-goog-api-key":key,"Content-Type":"application/json"},
    body:JSON.stringify({systemInstruction:{parts:[{text:systemPrompt}]},contents:[{role:"user",parts:[{text:JSON.stringify({application:app,policy_type:type,documents:modelSource})}]}],generationConfig:{responseMimeType:"application/json",responseJsonSchema:modelSchema(schema,documents),thinkingConfig:{thinkingLevel:"low"},maxOutputTokens:4096}}),
    signal:AbortSignal.timeout(35000)
   });
  } catch (e) {
   if (e instanceof Error && (isThrottle(e.message) || e.message === "QUOTA_UNAVAILABLE")) throw e;
   console.error("policy_generation_failed",JSON.stringify({model,elapsed_ms:Date.now()-generationStarted,error_name:e instanceof Error ? e.name : "unknown"}));
   throw new Error("ANALYSIS_FAILED");
  }
  console.log("policy_generation_response",JSON.stringify({model,elapsed_ms:Date.now()-generationStarted,status:response.status}));
  if (!response.ok) throw new Error("ANALYSIS_FAILED");
  const payload = await response.json();
  let analysis: any;
  try {
   analysis=JSON.parse(payload.candidates[0].content.parts.filter((p:any)=>!p.thought).map((p:any)=>p.text??"").join(""));
   normalizeAnalysisPositions(analysis);
   validateAnalysis(analysis,documents,type);
  } catch { throw new Error("INVALID_MODEL_OUTPUT"); }
  if (analysis.status === "error") return json(envelope(analysis));
  const {data:id,error} = await backend.rpc("store_policy_analysis",{p_user_id:owner,p_application:app,p_policy:type,p_requested:requested === "text" ? "text" : "url",p_document:doc,p_analysis:analysis});
  if (error || !id) throw new Error("ANALYSIS_FAILED");
  return json(envelope(analysis,id));
 } catch (e) {
  const code = e instanceof Error && messages[e.message] ? e.message : "ANALYSIS_FAILED";
  return json(envelope(failure(code)), isThrottle(code) ? 429 : code === "QUOTA_UNAVAILABLE" ? 503 : 200);
 }
});
