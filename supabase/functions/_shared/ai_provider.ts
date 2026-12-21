// Provider-independent AI call. Choose the provider with AI_PROVIDER:
//   anthropic (default): ANTHROPIC_API_KEY, optional AI_MODEL
//   openai:              OPENAI_API_KEY, optional OPENAI_BASE_URL and AI_MODEL
//                        (works with any OpenAI-compatible chat completions API)
import { ConfigError, requireEnv } from "./http.ts";

export interface AiRequest {
  system: string;
  user: string;
  maxTokens?: number;
  webSearch?: boolean;
  /// Prefer a faster model (short, conversational replies).
  fast?: boolean;
}

export class ProviderError extends Error {
  constructor(public readonly status: number, message: string) {
    super(message);
  }
}

export function providerSupportsSearch(): boolean {
  return (Deno.env.get("AI_PROVIDER") ?? "anthropic") === "anthropic";
}

export function callModel(req: AiRequest): Promise<string> {
  const provider = Deno.env.get("AI_PROVIDER") ?? "anthropic";
  if (provider === "anthropic") return callAnthropic(req);
  if (provider === "openai") return callOpenAi(req);
  throw new ConfigError("AI_PROVIDER");
}

async function callAnthropic(req: AiRequest): Promise<string> {
  const key = requireEnv("ANTHROPIC_API_KEY");
  const body: Record<string, unknown> = {
    model: Deno.env.get("AI_MODEL") ?? "claude-sonnet-5-5",
    max_tokens: req.maxTokens ?? 2000,
    system: req.system,
    messages: [{ role: "user", content: req.user }],
  };
  if (req.webSearch) {
    body.tools = [{ type: "web_search_20250305", name: "web_search", max_uses: 3 }];
  }
  const res = await fetch("https://api.anthropic.com/v1/messages", {
    method: "POST",
    headers: { "content-type": "application/json", "x-api-key": key, "anthropic-version": "2023-06-01" },
    body: JSON.stringify(body),
    signal: AbortSignal.timeout(80_000),
  });
  if (!res.ok) throw new ProviderError(res.status, `anthropic ${res.status}: ${(await res.text()).slice(0, 300)}`);
  const data = await res.json() as { content?: Array<{ type: string; text?: string }> };
  const texts = (data.content ?? []).filter((b) => b.type === "text" && b.text).map((b) => b.text as string);
  return texts.join("\n");
}

async function callOpenAi(req: AiRequest): Promise<string> {
  const key = requireEnv("OPENAI_API_KEY");
  const base = (Deno.env.get("OPENAI_BASE_URL") ?? "https://api.openai.com/v1").replace(/\/$/, "");
  const gemini = base.includes("generativelanguage.googleapis.com");
  const normal = Deno.env.get("AI_MODEL") ?? (gemini ? "gemini-flash-latest" : "gpt-4.1");
  if (req.fast && gemini) {
    const fastModel = Deno.env.get("AI_FAST_MODEL") ?? "gemini-flash-lite-latest";
    try {
      return await openAiCall(base, key, gemini, fastModel, req);
    } catch (e) {
      // Fast model unavailable for this key: use the normal one.
      if (!(e instanceof ProviderError) || ![400, 403, 404].includes(e.status)) throw e;
    }
  }
  return await openAiCall(base, key, gemini, normal, req);
}

async function openAiCall(base: string, key: string, gemini: boolean, model: string, req: AiRequest): Promise<string> {
  const res = await fetch(`${base}/chat/completions`, {
    method: "POST",
    headers: { "content-type": "application/json", authorization: `Bearer ${key}` },
    body: JSON.stringify({
      model,
      // Gemini models reason before answering and that counts towards the
      // token budget, so keep reasoning low and allow more room.
      max_tokens: (req.maxTokens ?? 2000) * (gemini ? 3 : 1),
      ...(gemini ? { reasoning_effort: "low" } : {}),
      response_format: { type: "json_object" },
      messages: [{ role: "system", content: req.system }, { role: "user", content: req.user }],
    }),
    signal: AbortSignal.timeout(80_000),
  });
  if (!res.ok) throw new ProviderError(res.status, `openai ${res.status}: ${(await res.text()).slice(0, 300)}`);
  const data = await res.json() as { choices?: Array<{ message?: { content?: string } }> };
  return data.choices?.[0]?.message?.content ?? "";
}

/** Extracts the first JSON object from a model reply. */
export function parseJsonObject(text: string): Record<string, unknown> | null {
  const start = text.indexOf("{");
  const end = text.lastIndexOf("}");
  if (start < 0 || end <= start) return null;
  try {
    const v = JSON.parse(text.slice(start, end + 1));
    return v && typeof v === "object" && !Array.isArray(v) ? v as Record<string, unknown> : null;
  } catch {
    return null;
  }
}
