// POST /functions/v1/ai-tutor
// Body: { "task": "chat_en" | "chat_zh" | "assess_writing" | "assess_speaking"
//                | "generate_practice" | "generate_task1" | "example",
//         "input": { ...structured fields... } }
// Response: { "result": { ... } }
//
// Prompts live in prompts.ts; the app sends structured input only. Every call
// is authenticated, counted against a daily quota and logged.
import { adminClient, authenticate } from "../_shared/auth.ts";
import { callModel, parseJsonObject, ProviderError, providerSupportsSearch } from "../_shared/ai_provider.ts";
import { ConfigError, corsHeaders, errorResponse, json } from "../_shared/http.ts";
import { buildTask } from "./prompts.ts";

const DAILY_LIMIT = Number(Deno.env.get("AI_DAILY_LIMIT") ?? "80");
const MAX_BODY_BYTES = 64_000;

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return errorResponse("method_not_allowed", "Use POST.", 405);

  const started = Date.now();
  let userId: string | null = null;
  let task = "unknown";
  try {
    const auth = await authenticate(req);
    if (!auth) return errorResponse("unauthenticated", "Please sign in again.", 401);
    userId = auth.user.id;

    const raw = await req.text();
    if (raw.length > MAX_BODY_BYTES) return errorResponse("bad_request", "Request too large.", 400);
    let body: { task?: unknown; input?: unknown };
    try {
      body = JSON.parse(raw);
    } catch {
      return errorResponse("bad_request", "Invalid JSON.", 400);
    }
    task = typeof body.task === "string" ? body.task.slice(0, 40) : "unknown";
    const input = body.input && typeof body.input === "object" ? body.input as Record<string, unknown> : {};
    const spec = buildTask(task, input);
    if (!spec) return errorResponse("bad_request", "Unknown AI task.", 400);
    if (spec.webSearch && !providerSupportsSearch()) {
      return errorResponse("service_not_configured", "News stories need web search, which this server's AI provider does not offer.", 503);
    }

    const admin = adminClient();
    const { data: allowed, error: quotaError } = await admin.rpc("consume_ai_quota", { p_user: userId, p_limit: DAILY_LIMIT });
    if (quotaError) throw new Error(`quota: ${quotaError.message}`);
    if (allowed !== true) {
      return errorResponse("quota_exceeded", "You've reached today's AI limit (or are sending requests too quickly). Lessons without AI are still available.", 429);
    }

    // One retry if the model's reply is not valid JSON of the right shape.
    let result: Record<string, unknown> | null = null;
    for (let attempt = 0; attempt < 2 && !result; attempt++) {
      const text = await callModel({ system: spec.system, user: spec.user, maxTokens: spec.maxTokens, webSearch: spec.webSearch, fast: spec.fast });
      const parsed = parseJsonObject(text);
      if (parsed && spec.validate(parsed)) result = parsed;
    }
    await log(admin, userId, task, !!result, Date.now() - started);
    if (!result) return errorResponse("internal_error", "The AI reply came back in an unexpected format. Please try again.", 502);
    return json({ result });
  } catch (e) {
    if (userId) await log(adminClientSafe(), userId, task, false, Date.now() - started);
    if (e instanceof ConfigError) {
      console.error("ai-tutor config:", e.message);
      return errorResponse("service_not_configured", "The AI service is not configured on the server yet.", 503);
    }
    if (e instanceof ProviderError) {
      console.error("ai-tutor provider:", e.message);
      return errorResponse(e.status === 429 ? "rate_limited" : "internal_error",
        e.status === 429 ? "The AI service is busy. Please wait a minute and try again." : "The AI service had a problem. Please try again.",
        e.status === 429 ? 429 : 502);
    }
    console.error("ai-tutor unexpected:", e);
    return errorResponse("internal_error", "Something went wrong. Please try again.", 500);
  }
});

function adminClientSafe() {
  try {
    return adminClient();
  } catch {
    return null;
  }
}

// deno-lint-ignore no-explicit-any
async function log(admin: any, userId: string, task: string, ok: boolean, latency: number) {
  if (!admin) return;
  try {
    await admin.from("ai_usage_events").insert({ user_id: userId, task, ok, latency_ms: latency });
  } catch (e) {
    console.error("ai-tutor log failed", e);
  }
  console.log(JSON.stringify({ fn: "ai-tutor", user: userId, task, ok, latency_ms: latency }));
}
