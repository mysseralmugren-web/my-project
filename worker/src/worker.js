const ALLOWED_ORIGINS = new Set([
  "https://mysseralmuqrinfactory.sa",
  "https://www.mysseralmuqrinfactory.sa",
  "https://mysseralmuqrinfactory.com"
]);

function corsHeaders(origin) {
  const allowOrigin = ALLOWED_ORIGINS.has(origin) ? origin : "https://mysseralmuqrinfactory.sa";
  return {
    "Access-Control-Allow-Origin": allowOrigin,
    "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
    "Access-Control-Allow-Headers": "Content-Type, Authorization, Idempotency-Key",
    "Vary": "Origin"
  };
}

async function signHmacHex(secret, payload) {
  const key = await crypto.subtle.importKey(
    "raw",
    new TextEncoder().encode(secret),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"]
  );
  const sig = await crypto.subtle.sign("HMAC", key, new TextEncoder().encode(payload));
  return Array.from(new Uint8Array(sig)).map((b) => b.toString(16).padStart(2, "0")).join("");
}

function isAdminAuthorized(request, env) {
  const expected = (env.ALMUQRIN_ADMIN_TOKEN || "").trim();
  if (!expected) return false;
  return (request.headers.get("Authorization") || "").trim() === `Bearer ${expected}`;
}

export default {
  async fetch(request, env) {
    const origin = request.headers.get("Origin") || "";
    const headersBase = corsHeaders(origin);

    if (request.method === "OPTIONS") {
      return new Response(null, { status: 204, headers: headersBase });
    }

    const url = new URL(request.url);
    const path = url.pathname;

    if (path === "/api/qr/lookup" && request.method === "GET") {
      const upstreamUrl = new URL(env.N8N_QR_LOOKUP_URL);
      url.searchParams.forEach((v, k) => upstreamUrl.searchParams.set(k, v));
      const upstream = await fetch(upstreamUrl.toString(), { method: "GET" });
      const bodyText = await upstream.text();
      const cacheControl =
        upstream.status === 200
          ? "public, max-age=60, s-maxage=300, stale-while-revalidate=600"
          : "no-store";
      return new Response(bodyText, {
        status: upstream.status,
        headers: { ...headersBase, "Content-Type": "application/json; charset=utf-8", "Cache-Control": cacheControl }
      });
    }

    if (path === "/api/qr/issue" && request.method === "POST") {
      const rawBody = await request.text();
      const timestamp = String(Date.now());
      const signature = await signHmacHex(env.ALMUQRIN_HMAC_SECRET, `${timestamp}.${rawBody}`);
      const upstream = await fetch(env.N8N_QR_ISSUE_URL, {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "X-Timestamp": timestamp,
          "X-Signature-HMAC-SHA256": signature,
          "Idempotency-Key": request.headers.get("Idempotency-Key") || ""
        },
        body: rawBody
      });
      return new Response(await upstream.text(), {
        status: upstream.status,
        headers: { ...headersBase, "Content-Type": "application/json; charset=utf-8", "Cache-Control": "no-store" }
      });
    }

    if (path === "/api/qr/pending" && request.method === "GET") {
      if (!isAdminAuthorized(request, env)) {
        return new Response(JSON.stringify({ ok: false, error: "UNAUTHORIZED" }), {
          status: 401,
          headers: { ...headersBase, "Content-Type": "application/json; charset=utf-8" }
        });
      }
      const upstream = await fetch(env.N8N_QR_PENDING_URL, { method: "GET" });
      return new Response(await upstream.text(), {
        status: upstream.status,
        headers: { ...headersBase, "Content-Type": "application/json; charset=utf-8", "Cache-Control": "no-store" }
      });
    }

    if (path === "/api/qr/approve" && request.method === "POST") {
      if (!isAdminAuthorized(request, env)) {
        return new Response(JSON.stringify({ ok: false, error: "UNAUTHORIZED" }), {
          status: 401,
          headers: { ...headersBase, "Content-Type": "application/json; charset=utf-8" }
        });
      }
      const rawBody = await request.text();
      const timestamp = String(Date.now());
      const signature = await signHmacHex(env.ALMUQRIN_HMAC_SECRET, `${timestamp}.${rawBody}`);
      const upstream = await fetch(env.N8N_QR_APPROVE_URL, {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "X-Timestamp": timestamp,
          "X-Signature-HMAC-SHA256": signature,
          "Idempotency-Key": request.headers.get("Idempotency-Key") || ""
        },
        body: rawBody
      });
      return new Response(await upstream.text(), {
        status: upstream.status,
        headers: { ...headersBase, "Content-Type": "application/json; charset=utf-8", "Cache-Control": "no-store" }
      });
    }

    return new Response(JSON.stringify({ ok: false, error: "NOT_FOUND" }), {
      status: 404,
      headers: { ...headersBase, "Content-Type": "application/json; charset=utf-8" }
    });
  }
};
