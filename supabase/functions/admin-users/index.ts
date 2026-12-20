// POST /functions/v1/admin-users   (administrator only)
// Body: { "action": "set_password", "user_id": "<uuid>", "password": "<new password>" }
//
// Lets the FluentMe administrator set a new password for a learner who asked
// for a reset. The caller must pass is_admin() (Google sign-in with an email in
// app_admins). Pending reset requests for that learner are closed.
import { adminClient, authenticate } from "../_shared/auth.ts";
import { ConfigError, corsHeaders, errorResponse, json } from "../_shared/http.ts";

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return errorResponse("method_not_allowed", "Use POST.", 405);
  try {
    const auth = await authenticate(req);
    if (!auth) return errorResponse("unauthenticated", "Please sign in again.", 401);
    const { data: isAdmin, error: adminErr } = await auth.userClient.rpc("is_admin");
    if (adminErr || isAdmin !== true) return errorResponse("unauthenticated", "Administrator access only.", 403);

    let body: { action?: unknown; user_id?: unknown; password?: unknown };
    try {
      body = await req.json();
    } catch {
      return errorResponse("bad_request", "Invalid JSON.", 400);
    }
    if (body.action !== "set_password") return errorResponse("bad_request", "Unknown action.", 400);
    if (typeof body.user_id !== "string" || !UUID.test(body.user_id)) return errorResponse("bad_request", "Invalid learner.", 400);
    if (typeof body.password !== "string" || body.password.length < 8 || body.password.length > 72) {
      return errorResponse("bad_request", "The new password must be 8 to 72 characters.", 400);
    }
    if (body.user_id === auth.user.id) return errorResponse("bad_request", "Change your own password from your profile.", 400);

    const admin = adminClient();
    const { error } = await admin.auth.admin.updateUserById(body.user_id, { password: body.password });
    if (error) {
      console.error("admin-users: update failed", error.message);
      return errorResponse("internal_error", "Could not set the password. Please try again.", 500);
    }
    await admin.from("password_reset_requests")
      .update({ status: "done", handled_at: new Date().toISOString() })
      .eq("user_id", body.user_id).eq("status", "pending");
    console.log(JSON.stringify({ fn: "admin-users", action: "set_password", by: auth.user.id, for: body.user_id }));
    return json({ ok: true });
  } catch (e) {
    if (e instanceof ConfigError) return errorResponse("service_not_configured", "Account service is not configured.", 503);
    console.error("admin-users: unexpected", e);
    return errorResponse("internal_error", "Something went wrong. Please try again.", 500);
  }
});
