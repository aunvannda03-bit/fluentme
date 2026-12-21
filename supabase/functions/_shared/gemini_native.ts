// Direct calls to Google's Gemini API (native endpoint), for features the
// OpenAI-compatible endpoint does not cover: speech (TTS) and reading
// scanned PDFs. Uses the same Gemini key as the tutor (OPENAI_API_KEY when
// OPENAI_BASE_URL points at Google).
import { ConfigError } from "./http.ts";

const ROOT = "https://generativelanguage.googleapis.com/v1beta";

export function geminiKey(): string {
  const base = Deno.env.get("OPENAI_BASE_URL") ?? "";
  const key = Deno.env.get("GEMINI_API_KEY") ?? (base.includes("generativelanguage") ? Deno.env.get("OPENAI_API_KEY") : undefined);
  if (!key) throw new ConfigError("Gemini key not configured");
  return key;
}

export class GeminiError extends Error {
  constructor(public status: number, message: string) {
    super(message);
  }
}

export async function generate(model: string, body: unknown, timeoutMs = 120_000): Promise<Record<string, unknown>> {
  const res = await fetch(`${ROOT}/models/${model}:generateContent`, {
    method: "POST",
    headers: { "content-type": "application/json", "x-goog-api-key": geminiKey() },
    body: JSON.stringify(body),
    signal: AbortSignal.timeout(timeoutMs),
  });
  if (!res.ok) {
    const t = await res.text();
    throw new GeminiError(res.status, t.slice(0, 300));
  }
  return await res.json();
}

let ttsModels: string[] | null = null;

/// Text-to-speech models available to this key, newest names first.
export async function ttsModelCandidates(): Promise<string[]> {
  if (ttsModels) return ttsModels;
  const fallback = ["gemini-2.5-flash-preview-tts", "gemini-2.5-flash-tts", "gemini-2.5-pro-preview-tts"];
  try {
    const res = await fetch(`${ROOT}/models?pageSize=200`, { headers: { "x-goog-api-key": geminiKey() }, signal: AbortSignal.timeout(10_000) });
    if (res.ok) {
      const j = await res.json() as { models?: { name?: string }[] };
      const found = (j.models ?? []).map((m) => (m.name ?? "").replace(/^models\//, "")).filter((n) => n.includes("tts"));
      // Fastest first: "lite", then "flash", newest version first.
      const rank = (n: string) => (n.includes("lite") ? 2 : 0) + (n.includes("flash") ? 1 : 0) - (n.includes("preview") ? 0.5 : 0);
      found.sort((a, b) => rank(b) - rank(a) || b.localeCompare(a));
      ttsModels = [...new Set([...found, ...fallback])];
      return ttsModels;
    }
  } catch { /* use fallback */ }
  return fallback;
}

export function textModel(): string {
  return Deno.env.get("AI_MODEL") ?? "gemini-flash-latest";
}

/** Base64 without blowing the stack on large buffers. */
export function toBase64(bytes: Uint8Array): string {
  let s = "";
  for (let i = 0; i < bytes.length; i += 0x8000) {
    s += String.fromCharCode(...bytes.subarray(i, i + 0x8000));
  }
  return btoa(s);
}

/** Wraps 16-bit mono PCM in a WAV header. */
export function pcmToWav(pcm: Uint8Array, rate = 24000): Uint8Array {
  const out = new Uint8Array(44 + pcm.length);
  const v = new DataView(out.buffer);
  const w = (o: number, s: string) => [...s].forEach((c, i) => v.setUint8(o + i, c.charCodeAt(0)));
  w(0, "RIFF");
  v.setUint32(4, 36 + pcm.length, true);
  w(8, "WAVE");
  w(12, "fmt ");
  v.setUint32(16, 16, true);
  v.setUint16(20, 1, true);
  v.setUint16(22, 1, true);
  v.setUint32(24, rate, true);
  v.setUint32(28, rate * 2, true);
  v.setUint16(32, 2, true);
  v.setUint16(34, 16, true);
  w(36, "data");
  v.setUint32(40, pcm.length, true);
  out.set(pcm, 44);
  return out;
}
