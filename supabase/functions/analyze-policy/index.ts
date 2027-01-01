import { createClient } from "npm:@supabase/supabase-js@2";
import schema from "../_shared/analysis.schema.json" with { type: "json" };
import { normalizeAnalysisPositions, systemPrompt, validateAnalysis } from "../_shared/policy_analysis_contract.ts";

const cors = { "Access-Control-Allow-Origin": "*", "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info" };
const json = (value: unknown, status = 200) => new Response(JSON.stringify(value), { status, headers: { ...cors, "Content-Type": "application/json" } });
const messages: Record<string, [string,string]> = {
 INVALID_SOURCE: ["Invalid source.", "المصدر غير صالح."],
 POLICY_NOT_FOUND: ["No matching policy was found.", "لم يتم العثور على سياسة مطابقة."],
 FETCH_FAILED: ["Could not retrieve the policy.", "تعذر جلب السياسة."],
 EMPTY_POLICY: ["No usable policy text was found.", "لم يتم العثور على نص صالح."],
 ANALYSIS_FAILED: ["Analysis could not be completed.", "تعذر إكمال التحليل."],
 INVALID_MODEL_OUTPUT: ["The model response could not be validated.", "تعذر التحقق من استجابة النموذج."],
 RATE_LIMITED: ["The provider request limit was reached.", "تم بلوغ حد الطلبات."]
};
function prepareModelSource(source: string): string {
 const marker = /=== (PRIVACY POLICY|TERMS OF SERVICE) \(([^\n]+)\) ===\n/g;
 const matches = [...source.matchAll(marker)];
 if (!matches.length) return source.length <= 60000 ? source : `${source.slice(0, 42000)}\n\n[SELECTED EXCERPTS; MIDDLE TEXT OMITTED]\n\n${source.slice(-18000)}`;
 const budget = matches.length > 1 ? 30000 : 60000;
 return matches.map((match, index) => {
  const start = match.index! + match[0].length;
  const end = index + 1 < matches.length ? matches[index + 1].index! : source.length;
  const text = source.slice(start, end).trim();
  const excerpt = text.length <= budget
   ? text
   : `${text.slice(0, Math.floor(budget * 0.7))}\n\n[SELECTED EXCERPTS; MIDDLE TEXT OMITTED]\n\n${text.slice(-Math.floor(budget * 0.3))}`;
  return `=== ${match[1]} (${match[2]}) ===\n${excerpt}`;
 }).join("\n\n");
}
function failure(code: string) {
 const [message_en,message_ar] = messages[code] ?? messages.ANALYSIS_FAILED;
 return { status:"error", analysis_summary:[], report_sections:[], privacy_concerns:[], policy_evidence:[], decision_guidance:null, issues:[{code,message_en,message_ar}] };
}
async function tavily(path: string, body: unknown) {
 const key = Deno.env.get("TAVILY_API_KEY");
 if (!key) throw new Error("FETCH_FAILED");
 const r = await fetch("https://api.tavily.com/"+path, {method:"POST", headers:{"Authorization":"Bearer "+key,"Content-Type":"application/json"},body:JSON.stringify(body), signal:AbortSignal.timeout(30000)});
 if (r.status === 429) throw new Error("RATE_LIMITED");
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
 let user: any = null;
 try { const authResult = await client.auth.getUser(); user = authResult.data.user; } catch { /* Guests may analyze without saving a report. */ }
 let b: any;
 try { b = await req.json(); } catch { return json({error:"Invalid JSON"},400); }
 const app = String(b.application ?? "").trim(), type = b.policy_type;
 let requested = b.source_type;
 const doc = {source_type:requested === "store" || requested === "automatic" || requested === "combined" ? "url" : requested, url:null as string|null, urls:[] as string[], verified:false, version:null, published_at:null, retrieved_at:null as string|null};
 const envelope = (analysis:unknown, id?:string) => ({id,application:app,policy_type:type,requested_source:requested,source_document:doc,analysis});
 try {
  if (!app || app.length > 200 || !["privacy","terms","both"].includes(type) || !["automatic","combined","text","url","store"].includes(requested)) throw new Error("INVALID_SOURCE");
  let source = "";
  let target = requested === "automatic" ? "" : String(b.source_url ?? "");
  if (requested === "automatic") {
    const columns = type === "both" ? ["privacy_policy_url","terms_url"] : [type === "privacy" ? "privacy_policy_url" : "terms_url"];
    const {data: catalogRow, error: catalogError} = await client.from("applications").select([...columns,"app_store_url","google_play_url"].join(",")).ilike("name_en", app).maybeSingle();
    if (catalogError) throw new Error("FETCH_FAILED");
    const links = columns.map((column:string) => ({type:column === "privacy_policy_url" ? "privacy" : "terms", url:catalogRow?.[column]})).filter((x:any) => typeof x.url === "string" && x.url.trim());
    if (links.length) { requested = "combined"; b.source_urls = links; }
    else if (catalogRow?.app_store_url || catalogRow?.google_play_url) {
      requested = "store";
      target = String(catalogRow.app_store_url || catalogRow.google_play_url);
    }
    else if (String(b.policy_text ?? "").trim()) { requested = "text"; doc.source_type = "text"; source = String(b.policy_text); }
    else throw new Error("POLICY_NOT_FOUND");
  }
  if (requested === "text") source = String(b.policy_text ?? "");
  else if (requested === "combined") {
   let links = b.source_urls;
   if (links && !Array.isArray(links)) links = Object.entries(links).map(([type,url]) => ({type,url}));
   if (!Array.isArray(links)) throw new Error("INVALID_SOURCE");
   const valid = links.filter((item:any) => item && ["privacy","terms"].includes(item.type) && typeof item.url === "string" && item.url.trim());
   if (!valid.length || valid.length > 2) throw new Error("INVALID_SOURCE");
   for (const item of valid) {
    let parsed: URL; try { parsed = new URL(item.url); } catch { throw new Error("INVALID_SOURCE"); }
    if (parsed.protocol !== "https:" || parsed.username || parsed.password) throw new Error("INVALID_SOURCE");
   }
   const extractStarted = Date.now();
   let documents: any[] = [];
   try {
    const extracted = await tavily("extract",{urls:valid.map((item:any) => item.url),format:"text"});
    const results = extracted.results ?? [];
    documents = valid.map((item:any) => {
     const result = results.find((r:any) => r.url === item.url) ?? results[valid.indexOf(item)];
     return {type:item.type,url:item.url,text:result?.raw_content ?? ""};
    }).filter((item:any) => item.text.trim());
   } catch (e) {
    console.log("policy_links_extract_failed",JSON.stringify({application:app,error_name:e instanceof Error ? e.name : "unknown"}));
   }
   {
    const {data: catalogRow} = await client.from("applications").select("app_store_url,google_play_url").ilike("name_en",app).maybeSingle();
    const storeUrl = catalogRow?.app_store_url || catalogRow?.google_play_url;
    if (storeUrl) {
     const wantedTypes = type === "both" ? ["privacy","terms"] : [type];
     for (const missingType of wantedTypes.filter((kind:string) => !documents.some((item:any) => item.type === kind))) {
      const policyTerm = missingType === "terms" ? "terms of service" : "privacy policy";
      const found = await tavily("search",{query:app+" official "+policyTerm+" app listing "+storeUrl,max_results:8});
      const candidate = (found.results ?? []).find((r:any) => {
       try {const x=new URL(r.url); return x.protocol==="https:" && !["apps.apple.com","play.google.com"].includes(x.hostname) && (String(r.title).toLowerCase().includes(app.toLowerCase()) || /privacy|terms|policy|legal/i.test(x.pathname));} catch {return false;}
      });
      if (candidate) {
       const fallback = await tavily("extract",{urls:[candidate.url],format:"text"});
       const text = fallback.results?.[0]?.raw_content ?? "";
       if (text.trim()) documents.push({type:missingType,url:candidate.url,text});
      }
     }
    }
   }
   if (!documents.length) throw new Error("EMPTY_POLICY");
   source = documents.map((item:any) => `=== ${item.type === "privacy" ? "PRIVACY POLICY" : "TERMS OF SERVICE"} (${item.url}) ===\n${item.text}`).join("\n\n");
   console.log("policy_extract_complete",JSON.stringify({elapsed_ms:Date.now()-extractStarted,document_count:documents.length,characters:source.length}));
   doc.urls = documents.map((item:any) => item.url);
   doc.url = doc.urls.join("\n");
   doc.source_type = "url";
  }
  else {
   let u: URL; try { u = new URL(target); } catch { throw new Error("INVALID_SOURCE"); }
   if (!["https:"].includes(u.protocol) || u.username || u.password) throw new Error("INVALID_SOURCE");
   if (requested === "store") {
    if (!["apps.apple.com","play.google.com"].includes(u.hostname)) throw new Error("INVALID_SOURCE");
    const requestedTypes = type === "both" ? ["privacy","terms"] : [type];
    const documents: any[] = [];
    for (const requestedType of requestedTypes) {
     const policyTerm = requestedType === "terms" ? "terms of service" : "privacy policy";
     const found = await tavily("search",{query:app+" official "+policyTerm+" app listing "+target,max_results:8});
     const candidate = (found.results ?? []).find((r:any) => {
      try {const x=new URL(r.url); return x.protocol==="https:" && !["apps.apple.com","play.google.com"].includes(x.hostname) && (String(r.title).toLowerCase().includes(app.toLowerCase()) || /privacy|terms|policy|legal/i.test(x.pathname));} catch {return false;}
     });
     if (!candidate) continue;
     const extracted = await tavily("extract",{urls:[candidate.url],format:"text"});
     const text = extracted.results?.[0]?.raw_content ?? "";
     if (text.trim()) documents.push({type:requestedType,url:candidate.url,text});
    }
    if (!documents.length) throw new Error("POLICY_NOT_FOUND");
    source = documents.map((item:any) => `=== ${item.type === "privacy" ? "PRIVACY POLICY" : "TERMS OF SERVICE"} (${item.url}) ===\n${item.text}`).join("\n\n");
    doc.urls = documents.map((item:any) => item.url);
    doc.url = doc.urls.join("\n");
    doc.source_type = "url";
   } else {
    const extracted = await tavily("extract",{urls:[target],format:"text"});
    source = extracted.results?.[0]?.raw_content ?? "";
    doc.url = target;
    doc.source_type = "url";
   }
  }
  doc.retrieved_at = new Date().toISOString();
  if (!source.trim()) throw new Error("EMPTY_POLICY");
  if (source.length > 500000) throw new Error("ANALYSIS_FAILED");
  const modelSource = prepareModelSource(source);
  if (modelSource.length < source.length) console.log("policy_model_input_compacted",JSON.stringify({source_characters:source.length,model_characters:modelSource.length}));
  const key = Deno.env.get("GEMINI_API_KEY");
  if (!key) throw new Error("ANALYSIS_FAILED");
  const model = Deno.env.get("GEMINI_MODEL") ?? "gemini-3.5-flash-lite";
  const generationStarted = Date.now();
  let response: Response;
  try {
   response = await fetch("https://generativelanguage.googleapis.com/v1beta/models/"+encodeURIComponent(model)+":generateContent",{
    method:"POST",headers:{"x-goog-api-key":key,"Content-Type":"application/json"},
    body:JSON.stringify({systemInstruction:{parts:[{text:systemPrompt}]},contents:[{role:"user",parts:[{text:JSON.stringify({application:app,policy_type:type,policy_text:modelSource})}]}],generationConfig:{responseMimeType:"application/json",responseJsonSchema:schema,thinkingConfig:{thinkingLevel:"low"},maxOutputTokens:4096}}),
    signal:AbortSignal.timeout(35000)
   });
  } catch (e) {
   console.error("policy_generation_failed",JSON.stringify({model,elapsed_ms:Date.now()-generationStarted,error_name:e instanceof Error ? e.name : "unknown"}));
   throw new Error("ANALYSIS_FAILED");
  }
  console.log("policy_generation_response",JSON.stringify({model,elapsed_ms:Date.now()-generationStarted,status:response.status}));
  if (response.status === 429) throw new Error("RATE_LIMITED");
  if (!response.ok) throw new Error("ANALYSIS_FAILED");
  const payload = await response.json();
  let analysis: any;
  try {
   analysis=JSON.parse(payload.candidates[0].content.parts.filter((p:any)=>!p.thought).map((p:any)=>p.text??"").join(""));
   normalizeAnalysisPositions(analysis);
   validateAnalysis(analysis,source);
  } catch { throw new Error("INVALID_MODEL_OUTPUT"); }
  if (analysis.status === "error") return json(envelope(analysis));
  let id: string | undefined;
  if (user) {
   const {data:savedId,error} = await client.rpc("store_policy_analysis",{p_application:app,p_policy:type,p_requested:requested === "text" ? "text" : "url",p_document:doc,p_analysis:analysis});
   if (error) throw new Error("ANALYSIS_FAILED");
   id = savedId;
  }
  return json(envelope(analysis,id));
 } catch (e) {
  const code = e instanceof Error && messages[e.message] ? e.message : "ANALYSIS_FAILED";
  return json(envelope(failure(code)));
 }
});
