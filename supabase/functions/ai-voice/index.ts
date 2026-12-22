// POST /functions/v1/ai-voice
// Body: { "text": string (max 1200 chars), "voice": "female" | "male",
//         "first": boolean (first part of an utterance; only that one counts
//         against the daily quota, as the app sends long replies in parts) }
// Returns { "audio": base64 WAV, "mime": "audio/wav" } spoken by a natural
// Gemini voice, slowly and clearly. Counts against the daily AI quota.
import { adminClient, authenticate } from "../_shared/auth.ts";
import { GeminiError, generate, pcmToWav, toBase64, trimPcm, ttsModelCandidates } from "../_shared/gemini_native.ts";
import { ConfigError, corsHeaders, errorResponse, json } from "../_shared/http.ts";

const DAILY_LIMIT = Number(Deno.env.get("AI_DAILY_LIMIT") ?? "80");
const VOICES: Record<string, string> = { female: "Kore", male: "Charon" };
// Extra prebuilt voices for multi-speaker scenes (e.g. conference simulations).
const NAMED = ["Kore", "Charon", "Puck", "Aoede", "Fenrir", "Leda", "Orus", "Zephyr"];
let working: string | null = null;

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return errorResponse("method_not_allowed", "Use POST.", 405);
  try {
    const auth = await authenticate(req);
    if (!auth) return errorResponse("unauthenticated", "Please sign in again.", 401);
    let text = "";
    let voice = "female";
    let first = true;
    try {
      const body = await req.json();
      first = body?.first !== false;
      text = typeof body?.text === "string" ? body.text.trim().slice(0, 1200) : "";
      voice = NAMED.includes(body?.voice) ? body.voice : body?.voice === "male" ? "male" : "female";
    } catch {
      return errorResponse("bad_request", "Invalid JSON.", 400);
    }
    if (!text) return errorResponse("bad_request", "Nothing to say.", 400);

    if (first) {
      const { data: allowed, error: quotaError } = await adminClient().rpc("consume_ai_quota", { p_user: auth.user.id, p_limit: DAILY_LIMIT });
      if (quotaError) throw quotaError;
      if (allowed !== true) return errorResponse("quota_exceeded", "You've reached today's AI limit.", 429);
    }

    const body = {
      // Only the words to speak: a style instruction here gets read aloud by
      // some speech models. Pace is set by the app's playback speed.
      contents: [{ parts: [{ text }] }],
      generationConfig: {
        responseModalities: ["AUDIO"],
        speechConfig: { voiceConfig: { prebuiltVoiceConfig: { voiceName: VOICES[voice] ?? voice } } },
      },
    };
    const models = working ? [working] : await ttsModelCandidates();
    let lastError = "";
    for (const model of models) {
      try {
        const out = await generate(model, body, 25_000);
        const parts = ((out.candidates as { content?: { parts?: { inlineData?: { data?: string; mimeType?: string } }[] } }[] | undefined)?.[0]?.content?.parts) ?? [];
        const data = parts.find((p) => p.inlineData?.data)?.inlineData;
        if (!data?.data) {
          lastError = "no audio";
          continue;
        }
        working = model;
        const pcm = Uint8Array.from(atob(data.data), (c) => c.charCodeAt(0));
        const rate = Number(/rate=(\d+)/.exec(data.mimeType ?? "")?.[1] ?? "24000");
        return json({ audio: toBase64(pcmToWav(trimPcm(pcm, rate), rate)), mime: "audio/wav" });
      } catch (e) {
        if (e instanceof GeminiError) {
          lastError = `${e.status}`;
          if (e.status === 429) return errorResponse("rate_limited", "The natural voice is busy. Using your phone's voice.", 429);
          if (working === model) working = null;
          continue;
        }
        throw e;
      }
    }
    console.error("ai-voice: no working tts model", lastError);
    return errorResponse("service_not_configured", "Natural voices are not available right now.", 503);
  } catch (e) {
    if (e instanceof ConfigError) return errorResponse("service_not_configured", "Natural voices are not configured.", 503);
    console.error("ai-voice: unexpected", e);
    return errorResponse("internal_error", "Something went wrong.", 500);
  }
});
