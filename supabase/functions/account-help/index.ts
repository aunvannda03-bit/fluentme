// POST /functions/v1/account-help   (no sign-in required)
// Body: { "action": "reset_request", "email": "learner@gmail.com" }
//
// Records a password-reset request for the administrator. The response is the
// same whether or not the email has an account, so it cannot be used to find
// out who uses FluentMe. Rate limits live in request_password_reset().
import { adminClient } from "../_shared/auth.ts";
import { ConfigError, corsHeaders, errorResponse, json } from "../_shared/http.ts";

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return errorResponse("method_not_allowed", "Use POST.", 405);
  try {
    const raw = await req.text();
    if (raw.length > 2000) return errorResponse("bad_request", "Request too large.", 400);
    let body: { action?: unknown; email?: unknown };
    try {
      body = JSON.parse(raw);
    } catch {
      return errorResponse("bad_request", "Invalid JSON.", 400);
    }
    if (body.action !== "reset_request" || typeof body.email !== "string") {
      return errorResponse("bad_request", "Unknown request.", 400);
    }
    const email = body.email.trim().toLowerCase().slice(0, 254);
    if (!/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(email)) {
      return errorResponse("bad_request", "Enter a valid email address.", 400);
    }
    const { error } = await adminClient().rpc("request_password_reset", { p_email: email });
    if (error) {
      console.error("account-help: rpc failed", error.message);
      return errorResponse("internal_error", "Could not send your request. Please try again.", 500);
    }
    return json({ ok: true });
  } catch (e) {
    if (e instanceof ConfigError) return errorResponse("service_not_configured", "Account service is not configured.", 503);
    console.error("account-help: unexpected", e);
    return errorResponse("internal_error", "Could not send your request. Please try again.", 500);
  }
});
