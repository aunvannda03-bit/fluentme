// POST /functions/v1/delete-account
// Body: { "confirm": "DELETE" }
//
// Permanently deletes the caller's account. Storage objects under the user's
// folder in each private bucket are removed first; deleting the auth user then
// cascades through every table that references profiles.
import { adminClient, authenticate } from "../_shared/auth.ts";
import { ConfigError, corsHeaders, errorResponse, json } from "../_shared/http.ts";

// Private buckets that store per-user files under "<user_id>/...".
// Buckets are added in later phases (e.g. speaking recordings).
const USER_BUCKETS = (Deno.env.get("USER_STORAGE_BUCKETS") ?? "")
  .split(",").map((b) => b.trim()).filter(Boolean);

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return errorResponse("method_not_allowed", "Use POST.", 405);

  try {
    const auth = await authenticate(req);
    if (!auth) return errorResponse("unauthenticated", "Sign in again to delete your account.", 401);

    let body: unknown;
    try { body = await req.json(); } catch { body = null; }
    if ((body as { confirm?: unknown } | null)?.confirm !== "DELETE") {
      return errorResponse("bad_request", 'Confirmation required: send {"confirm":"DELETE"}.', 400);
    }

    const admin = adminClient();
    const userId = auth.user.id;

    for (const bucket of USER_BUCKETS) {
      await removeFolder(admin, bucket, userId);
    }

    const { error } = await admin.auth.admin.deleteUser(userId);
    if (error) {
      console.error("delete-account: deleteUser failed", { userId, message: error.message });
      return errorResponse("internal_error", "Account deletion failed. Please try again.", 500);
    }

    console.log("delete-account: deleted", { userId });
    return json({ deleted: true });
  } catch (e) {
    if (e instanceof ConfigError) {
      console.error("delete-account:", e.message);
      return errorResponse("service_not_configured", "Account service is not configured.", 503);
    }
    console.error("delete-account: unexpected", e);
    return errorResponse("internal_error", "Account deletion failed. Please try again.", 500);
  }
});

// deno-lint-ignore no-explicit-any
async function removeFolder(admin: any, bucket: string, prefix: string, depth = 0): Promise<void> {
  if (depth > 8) throw new Error("storage folder too deep");
  // Storage listing is paginated and non-recursive. Remove a page at a time and
  // re-list from the start; emptied folders disappear on their own.
  for (let round = 0; round < 1000; round++) {
    const { data, error } = await admin.storage.from(bucket).list(prefix, { limit: 100, offset: 0 });
    if (error) throw new Error(`storage list failed: ${error.message}`);
    if (!data || data.length === 0) return;

    const files: string[] = [];
    for (const item of data) {
      const path = `${prefix}/${item.name}`;
      if (item.id === null) await removeFolder(admin, bucket, path, depth + 1); // folder
      else files.push(path);
    }
    if (files.length) {
      const { error: rmError } = await admin.storage.from(bucket).remove(files);
      if (rmError) throw new Error(`storage remove failed: ${rmError.message}`);
    }
  }
  throw new Error("storage cleanup did not converge");
}
