// Shared HTTP helpers for FluentMe Edge Functions.

export const corsHeaders: Record<string, string> = {
  // Mobile clients don't need CORS; this keeps local web debugging working.
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

export type ErrorCode =
  | "method_not_allowed"
  | "unauthenticated"
  | "bad_request"
  | "rate_limited"
  | "quota_exceeded"
  | "service_not_configured"
  | "internal_error";

export function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

/** Errors never leak internals: callers get a stable code and safe message. */
export function errorResponse(code: ErrorCode, message: string, status: number): Response {
  return json({ error: { code, message } }, status);
}

export function requireEnv(name: string): string {
  const value = Deno.env.get(name);
  if (!value) throw new ConfigError(name);
  return value;
}

export class ConfigError extends Error {
  constructor(public readonly variable: string) {
    super(`Missing environment variable: ${variable}`);
  }
}
