// POST /functions/v1/ai-voice
// Body: { "text": string (max 1200 chars), "voice": "female" | "male",
//         "first": boolean (first part of an utterance; only that one counts
//         against the daily quota, as the app sends long replies in parts) }
// Returns { "audio": base64 WAV, "mime": "audio/wav" } spoken by a natural
// Gemini voice, slowly and clearly. Counts against the daily AI quota.
import { adminClient, authenticate } from "../_shared/auth.ts";
import { cleanPcm, decodeAudio, GeminiError, generate, pcmToWav, toBase64, trimPcm, ttsModelCandidates } from "../_shared/gemini_native.ts";
import { ConfigError, corsHeaders, errorResponse, json } from "../_shared/http.ts";

const DAILY_LIMIT = Number(Deno.env.get("AI_DAILY_LIMIT") ?? "80");
const VOICES: Record<string, string> = { female: "Kore", male: "Charon" };
// Extra prebuilt voices for multi-speaker scenes (e.g. conference simulations).
const NAMED = ["Kore", "Charon", "Puck", "Aoede", "Fenrir", "Leda", "Orus", "Zephyr"];
// The model that worked last, per mode ("fast" or "smooth").
const working: Record<string, string | null> = { fast: null, smooth: null };

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return errorResponse("method_not_allowed", "Use POST.", 405);
  try {
    const auth = await authenticate(req);
    if (!auth) return errorResponse("unauthenticated", "Please sign in again.", 401);
    let text = "";
    let voice = "female";
    let first = true;
    let fast = false;
    try {
      const body = await req.json();
      first = body?.first !== false;
      fast = body?.fast === true;
      text = typeof body?.text === "string" ? body.text.trim().slice(0, 1200) : "";
      voice = NAMED.includes(body?.voice) ? body.voice : body?.voice === "male" ? "male" : "female";
    } catch {
      return errorResponse("bad_request", "Invalid JSON.", 400);
    }
    if (!text) return errorResponse("bad_request", "Nothing to say.", 400);

    // The daily-limit check runs alongside the speech request to save time.
    const quota: Promise<boolean> = first
      ? Promise.resolve(adminClient().rpc("consume_ai_quota", { p_user: auth.user.id, p_limit: DAILY_LIMIT })).then(({ data, error }) => {
        if (error) throw error;
        return data === true;
      })
      : Promise.resolve(true);
    quota.catch(() => {});
    const mode = fast ? "fast" : "smooth";

    const body = {
      // Only the words to speak: a style instruction here gets read aloud by
      // some speech models. Pace is set by the app's playback speed.
      contents: [{ parts: [{ text }] }],
      generationConfig: {
        responseModalities: ["AUDIO"],
        speechConfig: { voiceConfig: { prebuiltVoiceConfig: { voiceName: VOICES[voice] ?? voice } } },
      },
    };
    // The model that worked last time first, then the others.
    const all = await ttsModelCandidates(fast);
    const w = working[mode];
    const models = w ? [w, ...all.filter((m) => m !== w)] : all;
    const tried: string[] = [];
    const started = Date.now();
    for (const model of models.slice(0, 4)) {
      // Leave time for a reply before the app gives up (about 40 s).
      const left = 34_000 - (Date.now() - started);
      if (left < 4_000) break;
      try {
        const out = await generate(model, body, Math.min(18_000, left));
        const parts = ((out.candidates as { content?: { parts?: { inlineData?: { data?: string; mimeType?: string } }[] } }[] | undefined)?.[0]?.content?.parts) ?? [];
        const data = parts.find((p) => p.inlineData?.data)?.inlineData;
        if (!data?.data) {
          tried.push(`${model}: no audio`);
          continue;
        }
        working[mode] = model;
        if (!(await quota)) return errorResponse("quota_exceeded", "You've reached today's AI limit.", 429);
        const bytes = Uint8Array.from(atob(data.data), (c) => c.charCodeAt(0));
        const { pcm, rate } = decodeAudio(bytes, data.mimeType ?? "");
        return json({ audio: toBase64(pcmToWav(trimPcm(cleanPcm(pcm), rate), rate)), mime: "audio/wav" });
      } catch (e) {
        if (working[mode] === model) working[mode] = null;
        if (e instanceof GeminiError) {
          tried.push(`${model}: HTTP ${e.status}`);
          if (e.status === 429) {
            console.error("ai-voice: rate limited", model, e.message);
            return errorResponse("rate_limited", `Google's speech service is busy or over its rate limit (${model}, HTTP 429). Wait a minute and try again.`, 429);
          }
          if (e.status === 401 || e.status === 403) {
            console.error("ai-voice: key refused", model, e.message);
            return errorResponse("service_not_configured", `Google refused the API key for speech (HTTP ${e.status}). Check the Gemini key and its billing.`, 503);
          }
          continue;
        }
        // Timeout or network error: try the next model.
        tried.push(`${model}: ${e instanceof Error ? e.name : "error"}`);
      }
    }
    console.error("ai-voice: no audio", tried.join("; "));
    return errorResponse("service_not_configured", `No speech model answered in time (${tried.join("; ") || "none tried"}).`, 503);
  } catch (e) {
    if (e instanceof ConfigError) return errorResponse("service_not_configured", "Natural voices are not configured.", 503);
    console.error("ai-voice: unexpected", e);
    return errorResponse("internal_error", "Something went wrong.", 500);
  }
});
