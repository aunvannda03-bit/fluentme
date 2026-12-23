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

// Fastest first (measured for a short sentence): 3.8 Flash Lite 1.6 s,
// 3.8 Flash 2.1 s, 3.1 Flash 2.5 s, 2.5 Flash 2.5-5 s, 2.5 Pro 3-10 s.
const FAST_ORDER = ["gemini-3.8-flash-lite-tts", "gemini-3.8-flash-tts", "gemini-3.1-flash-tts-preview", "gemini-2.5-flash-preview-tts"];

/// Text-to-speech models available to this key. "fast" puts the quickest
/// first (for live conversation); otherwise the cleanest-sounding first.
export async function ttsModelCandidates(fast = false): Promise<string[]> {
  const pinned = Deno.env.get("AI_TTS_MODEL");
  // 3.1 Flash TTS is second: much faster when 2.5 is slow (tested 2.5 s vs 5 s).
  const smooth = [...(pinned ? [pinned] : []), "gemini-2.5-flash-preview-tts", "gemini-2.5-flash-tts", "gemini-3.1-flash-tts-preview", "gemini-2.5-pro-preview-tts"];
  if (!ttsModels) {
    try {
      const res = await fetch(`${ROOT}/models?pageSize=200`, { headers: { "x-goog-api-key": geminiKey() }, signal: AbortSignal.timeout(10_000) });
      if (res.ok) {
        const j = await res.json() as { models?: { name?: string }[] };
        ttsModels = (j.models ?? []).map((m) => (m.name ?? "").replace(/^models\//, "")).filter((n) => n.includes("tts"));
      }
    } catch { /* use the lists below */ }
  }
  const found = ttsModels ?? [];
  const order = fast ? FAST_ORDER : smooth;
  const rank = (n: string) => (n.includes("flash") ? 2 : 0) - (n.includes("lite") ? 1.5 : 0) - (n.includes("preview") ? 0.5 : 0);
  const rest = [...found].sort((a, b) => rank(b) - rank(a) || b.localeCompare(a));
  const known = found.length ? order.filter((m) => found.includes(m)) : order;
  return [...new Set([...known, ...rest, ...smooth])];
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

/**
 * Removes the quiet hiss some speech models leave before and after the
 * voice (heard as radio-like noise between sentences), then fades the ends.
 * Input and output: 16-bit little-endian mono PCM.
 */
export function trimPcm(pcm: Uint8Array, rate = 24000): Uint8Array {
  const n = Math.floor(pcm.length / 2);
  if (n < rate / 10) return pcm;
  const v = new DataView(pcm.buffer, pcm.byteOffset, n * 2);
  const win = Math.floor(rate / 100); // 10 ms
  const windows = Math.floor(n / win);
  const rms = new Float64Array(windows);
  let peak = 0;
  for (let w = 0; w < windows; w++) {
    let sum = 0;
    for (let i = w * win; i < (w + 1) * win; i++) {
      const x = v.getInt16(i * 2, true);
      sum += x * x;
    }
    rms[w] = Math.sqrt(sum / win);
    if (rms[w] > peak) peak = rms[w];
  }
  if (peak < 500) return pcm;
  const threshold = Math.max(250, peak * 0.06);
  let first = 0;
  while (first < windows && rms[first] < threshold) first++;
  let last = windows - 1;
  while (last > first && rms[last] < threshold) last--;
  const start = Math.max(0, (first - 4) * win); // keep 40 ms before speech
  const end = Math.min(n, (last + 13) * win); // keep 120 ms after speech
  const out = new Uint8Array((end - start) * 2);
  out.set(pcm.subarray(start * 2, end * 2));
  const o = new DataView(out.buffer);
  const len = end - start;
  const fadeIn = Math.min(len, Math.floor(rate * 0.01));
  const fadeOut = Math.min(len, Math.floor(rate * 0.06));
  for (let i = 0; i < fadeIn; i++) o.setInt16(i * 2, Math.round(o.getInt16(i * 2, true) * (i / fadeIn)), true);
  for (let i = 0; i < fadeOut; i++) {
    const j = len - 1 - i;
    o.setInt16(j * 2, Math.round(o.getInt16(j * 2, true) * (i / fadeOut)), true);
  }
  return out;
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
