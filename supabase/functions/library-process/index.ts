// POST /functions/v1/library-process   (administrator only)
// Body: { "id": "<library item uuid>" }
//
// Body may include "text" and "pages": text the app already extracted from
// the PDF on the phone (preferred: large PDFs exceed the server's CPU limit).
// Otherwise the PDF is downloaded from the private "library" bucket and
// parsed here. Then it asks the AI to turn it into a lesson: summary, structure of the
// document, key phrases, vocabulary, quiz and speaking practice. The result
// is saved on the library item; the administrator then publishes it.
import { extractText, getDocumentProxy } from "npm:unpdf@3.1.0";
import { callModel, parseJsonObject, ProviderError } from "../_shared/ai_provider.ts";
import { authenticate } from "../_shared/auth.ts";
import { GeminiError, generate, textModel, toBase64 } from "../_shared/gemini_native.ts";
import { ConfigError, corsHeaders, errorResponse, json } from "../_shared/http.ts";

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const MAX_STORED = 60_000;
const MAX_FOR_AI = 20_000;

const CATEGORY: Record<string, string> = {
  ielts: "IELTS Academic practice material",
  vocabulary: "vocabulary list or glossary",
  note_verbale: "note verbale (third-person diplomatic note)",
  grammar: "English grammar material",
  diplomatic: "diplomatic document (e.g. press conference, speech, statement, letter, report or agreement)",
  general: "general knowledge material",
  other: "document",
};
const SKILL: Record<string, string> = { reading: "Reading", writing: "Writing", speaking: "Speaking", listening: "Listening" };

type Obj = Record<string, unknown>;
const isObj = (v: unknown): v is Obj => typeof v === "object" && v !== null && !Array.isArray(v);

function validLesson(v: Obj): boolean {
  const qs = v.quiz;
  return typeof v.summary === "string" && Array.isArray(v.structure) && Array.isArray(v.vocabulary) &&
    Array.isArray(qs) && qs.length >= 3 &&
    qs.every((q) => isObj(q) && typeof q.q === "string" && Array.isArray(q.options) && typeof q.answer === "number" &&
      q.answer >= 0 && q.answer < (q.options as unknown[]).length);
}

/** Reads a scanned (image-only) PDF with Gemini and returns its text. */
// deno-lint-ignore no-explicit-any
async function ocr(db: any, path: string): Promise<Response> {
  const file = await db.storage.from("library").download(path);
  if (file.error || !file.data) return errorResponse("bad_request", "Could not read the PDF from storage.", 422);
  const bytes = new Uint8Array(await file.data.arrayBuffer());
  if (bytes.length > 14 * 1024 * 1024) {
    return errorResponse("bad_request", "This scanned PDF is too large to read (over 14 MB). Please split it into smaller files.", 422);
  }
  try {
    const out = await generate(textModel(), {
      contents: [{
        parts: [
          { inlineData: { mimeType: "application/pdf", data: toBase64(bytes) } },
          {
            text: "This PDF may be scanned images. Transcribe its readable text in reading order as plain text. " +
              "Keep headings, article and paragraph numbers, and the original language (English, Khmer or other). " +
              "Do not summarise or translate. If it is very long, transcribe the first 15,000 words.",
          },
        ],
      }],
      generationConfig: { temperature: 0, maxOutputTokens: 32000 },
    }, 140_000);
    const parts = ((out.candidates as { content?: { parts?: { text?: string }[] } }[] | undefined)?.[0]?.content?.parts) ?? [];
    const text = parts.map((p) => p.text ?? "").join("").trim();
    if (text.length < 40) return errorResponse("bad_request", "No readable text was found in this PDF.", 422);
    return json({ text: text.slice(0, MAX_STORED) });
  } catch (e) {
    if (e instanceof GeminiError) {
      console.error("library-process: ocr", e.status, e.message);
      return errorResponse(e.status === 429 ? "rate_limited" : "internal_error",
        e.status === 429 ? "The AI is busy. Please try again in a minute." : "The AI could not read this scanned PDF.", 502);
    }
    throw e;
  }
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return errorResponse("method_not_allowed", "Use POST.", 405);
  let id = "";
  try {
    const auth = await authenticate(req);
    if (!auth) return errorResponse("unauthenticated", "Please sign in again.", 401);
    const { data: isAdmin, error: adminErr } = await auth.userClient.rpc("is_admin");
    if (adminErr || isAdmin !== true) return errorResponse("unauthenticated", "Administrator access only.", 403);

    let given = "";
    let givenPages = 0;
    let action = "process";
    try {
      const body = await req.json();
      id = typeof body?.id === "string" ? body.id : "";
      action = body?.action === "ocr" ? "ocr" : "process";
      given = typeof body?.text === "string" ? body.text.slice(0, MAX_STORED) : "";
      givenPages = typeof body?.pages === "number" ? Math.max(0, Math.floor(body.pages)) : 0;
    } catch {
      return errorResponse("bad_request", "Invalid JSON.", 400);
    }
    if (!UUID.test(id)) return errorResponse("bad_request", "Invalid item.", 400);

    // Everything runs as the signed-in administrator (RLS allows it), so the
    // function does not depend on the service-role key.
    const db = auth.userClient;
    const { data: item, error } = await db.from("library_items").select("id,title,category,subcategory,description,file_path").eq("id", id).maybeSingle();
    if (error) {
      console.error("library-process: select", error);
      return errorResponse("bad_request", `Could not read the library item (${error.message}).`, 500);
    }
    if (!item) return errorResponse("bad_request", "Library item not found.", 404);
    if (action === "ocr") return await ocr(db, item.file_path);
    await db.from("library_items").update({ status: "processing", error: null }).eq("id", id);

    const fail = async (message: string, status = 422) => {
      await db.from("library_items").update({ status: "failed", error: message }).eq("id", id);
      return errorResponse("bad_request", message, status);
    };

    let text = given.replace(/[ \t]+\n/g, "\n").replace(/\n{3,}/g, "\n\n").trim();
    let pages = givenPages;
    if (text.length < 40) {
      const file = await db.storage.from("library").download(item.file_path);
      if (file.error || !file.data) return await fail("Could not read the PDF from storage.");
      const bytes = new Uint8Array(await file.data.arrayBuffer());
      try {
        const pdf = await getDocumentProxy(bytes);
        const out = await extractText(pdf, { mergePages: true });
        pages = out.totalPages;
        text = (Array.isArray(out.text) ? out.text.join("\n") : out.text).replace(/[ \t]+\n/g, "\n").replace(/\n{3,}/g, "\n\n").trim();
      } catch (e) {
        console.error("library-process: pdf", e);
        return await fail("This PDF could not be read. Try another file.");
      }
    }
    if (text.length < 40) {
      return await fail("No text found. If this is a scanned PDF, tap Build lesson again so the AI can read the scan.");
    }

    const kind = (CATEGORY[item.category] ?? "document") + (item.subcategory ? ` (IELTS ${SKILL[item.subcategory] ?? ""})` : "");
    const system =
      "You are FluentMe's Diplomatic English teacher. Turn a document uploaded by the administrator into a British English lesson for B1–C1 learners " +
      "(Cambodian diplomats and students). Use ONLY the document: do not invent facts, names, dates or quotations, and do not attribute anything the document does not say. " +
      "Quote short phrases from the document exactly when showing structure and key phrases. Give Khmer translations for vocabulary. " +
      "Reply with one JSON object only, no markdown fences or commentary.";
    const user =
      `Document type: ${kind}. Title: ${item.title}. ${item.description ? `Note from admin: ${item.description}.` : ""}\n` +
      `<document>\n${text.slice(0, MAX_FOR_AI)}\n</document>\n` +
      `Return JSON: {"summary":string (3-4 sentences: what the document is and its purpose),` +
      `"structure":[{"part":string,"purpose":string,"example":string (short quote from the document)}] (the document's sections in order, 4-8),` +
      `"template":string (a reusable fill-in-the-blanks template of this document type, using [brackets] for parts to change),` +
      `"key_phrases":[{"phrase":string,"use":string}] (6-10 formal set phrases from the document),` +
      `"vocabulary":[{"term":string,"meaning":string,"khmer":string}] (8-12 terms),` +
      `"quiz":[{"q":string,"options":[string],"answer":number (0-based),"explanation":string}] (8 thinking questions that name the source by its title, never 'the document': meaning in context, correct usage, synonyms and collocations, applying a rule or provision to a short scenario, purpose and implications. NEVER ask about list order, first/last items, spelling variants, the title or formatting),` +
      `"speaking":[{"prompt":string,"model_answer":string}] (3 speaking tasks, e.g. read a section aloud, explain the purpose, role-play delivering it),` +
      `"hangman":[{"answer":string (a key word or short name from the document, letters and spaces only, 3-20 characters),"clue":string (a short clue in English that does not contain the answer)}] (12-20 items, facts must come from the document)}`;

    let lesson: Obj | null = null;
    for (let attempt = 0; attempt < 2 && !lesson; attempt++) {
      try {
        const out = await callModel({ system, user, maxTokens: 3500 });
        const parsed = parseJsonObject(out);
        if (parsed && validLesson(parsed)) lesson = parsed;
      } catch (e) {
        if (e instanceof ProviderError && attempt === 1) {
          console.error("library-process: provider", e.status, e.message);
        }
      }
    }
    if (!lesson) return await fail("The AI could not build a lesson from this document. Please try again.");

    const { error: upErr } = await db.rpc("library_save_lesson", { p_id: id, p_pages: pages, p_text: text.slice(0, MAX_STORED), p_lesson: lesson });
    if (upErr) {
      console.error("library-process: save", upErr);
      return errorResponse("bad_request", `The lesson was built but could not be saved (${upErr.message}).`, 500);
    }
    console.log(JSON.stringify({ fn: "library-process", id, pages, chars: text.length, by: auth.user.id }));
    return json({ ok: true, pages });
  } catch (e) {
    if (e instanceof ConfigError) return errorResponse("service_not_configured", "Library service is not configured.", 503);
    console.error("library-process: unexpected", e);
    return errorResponse("internal_error", "Something went wrong. Please try again.", 500);
  }
});
