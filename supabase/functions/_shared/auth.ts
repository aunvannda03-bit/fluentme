// Verifies the caller's Supabase JWT and returns the user.
import { createClient, type SupabaseClient, type User } from "npm:@supabase/supabase-js@2";
import { requireEnv } from "./http.ts";

export interface AuthContext {
  user: User;
  /** Client acting as the user: all queries go through RLS. */
  userClient: SupabaseClient;
}

export async function authenticate(req: Request): Promise<AuthContext | null> {
  const header = req.headers.get("Authorization") ?? "";
  if (!header.startsWith("Bearer ")) return null;
  const jwt = header.slice("Bearer ".length);

  const userClient = createClient(requireEnv("SUPABASE_URL"), requireEnv("SUPABASE_ANON_KEY"), {
    global: { headers: { Authorization: header } },
    auth: { persistSession: false, autoRefreshToken: false },
  });

  const { data, error } = await userClient.auth.getUser(jwt);
  if (error || !data.user) return null;
  return { user: data.user, userClient };
}

/** Service-role client. Server-side only; bypasses RLS — use sparingly. */
export function adminClient(): SupabaseClient {
  return createClient(requireEnv("SUPABASE_URL"), requireEnv("SUPABASE_SERVICE_ROLE_KEY"), {
    auth: { persistSession: false, autoRefreshToken: false },
  });
}
