// Checks a Google Play subscription with Google and records it for the
// signed-in user. The app calls it after a purchase or restore, and with
// { refresh: true } to re-check the user's known purchases (renewals,
// cancellations) when it starts.
//
// POST { productId, purchaseToken }   -> verify one purchase
// POST { refresh: true }              -> re-check this user's purchases
// 200  { plusUntil: string | null }   Plus until this time (null: no Plus)
// 4xx  { error: code }                 bad_request, not_signed_in,
//                                      invalid_purchase, other_account
// 503  { error: "not_configured" }     service account secret missing
//
// Needs the secret GOOGLE_SERVICE_ACCOUNT_JSON: a Google Cloud service
// account with access to this app in Play Console (docs/02 Dev/결제와 플러스.md).

import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "jsr:@supabase/supabase-js@2";

const PACKAGE_NAME = "com.ejpro.todayset";
const PRODUCTS = new Set(["plus_monthly", "plus_yearly"]);
const ENTITLED = new Set([
  "SUBSCRIPTION_STATE_ACTIVE",
  "SUBSCRIPTION_STATE_IN_GRACE_PERIOD",
  "SUBSCRIPTION_STATE_CANCELED", // until it expires
]);

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}

class HttpError extends Error {
  constructor(readonly status: number, readonly code: string) {
    super(code);
  }
}

// ---- Google OAuth (service account, RS256 JWT) ----

function b64url(bytes: Uint8Array): string {
  let s = "";
  for (const b of bytes) s += String.fromCharCode(b);
  return btoa(s).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

function pemToDer(pem: string): Uint8Array {
  const body = pem.replace(/-----[^-]+-----/g, "").replace(/\s+/g, "");
  return Uint8Array.from(atob(body), (c) => c.charCodeAt(0));
}

async function googleAccessToken(): Promise<string> {
  const raw = Deno.env.get("GOOGLE_SERVICE_ACCOUNT_JSON");
  if (!raw) throw new HttpError(503, "not_configured");
  const sa = JSON.parse(raw) as { client_email: string; private_key: string };
  const now = Math.floor(Date.now() / 1000);
  const enc = new TextEncoder();
  const header = b64url(enc.encode(JSON.stringify({ alg: "RS256", typ: "JWT" })));
  const claims = b64url(enc.encode(JSON.stringify({
    iss: sa.client_email,
    scope: "https://www.googleapis.com/auth/androidpublisher",
    aud: "https://oauth2.googleapis.com/token",
    iat: now,
    exp: now + 3600,
  })));
  const key = await crypto.subtle.importKey(
    "pkcs8",
    pemToDer(sa.private_key),
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const signature = new Uint8Array(
    await crypto.subtle.sign("RSASSA-PKCS1-v1_5", key, enc.encode(`${header}.${claims}`)),
  );
  const res = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion: `${header}.${claims}.${b64url(signature)}`,
    }),
  });
  if (!res.ok) {
    console.error("google token", res.status, await res.text());
    throw new HttpError(502, "google_auth_failed");
  }
  return (await res.json()).access_token as string;
}

async function sha256Hex(text: string): Promise<string> {
  const digest = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(text));
  return [...new Uint8Array(digest)].map((b) => b.toString(16).padStart(2, "0")).join("");
}

// ---- Play Developer API ----

type LineItem = {
  productId: string;
  expiryTime?: string;
  autoRenewingPlan?: { autoRenewEnabled?: boolean };
  offerDetails?: { basePlanId?: string };
};

type SubscriptionV2 = {
  subscriptionState: string;
  lineItems?: LineItem[];
  linkedPurchaseToken?: string;
  testPurchase?: Record<string, never>;
  externalAccountIdentifiers?: { obfuscatedExternalAccountId?: string };
};

async function getSubscription(accessToken: string, token: string): Promise<SubscriptionV2 | null> {
  const url = `https://androidpublisher.googleapis.com/androidpublisher/v3/applications/` +
    `${PACKAGE_NAME}/purchases/subscriptionsv2/tokens/${encodeURIComponent(token)}`;
  const res = await fetch(url, { headers: { Authorization: `Bearer ${accessToken}` } });
  if (res.status === 400 || res.status === 404 || res.status === 410) return null;
  if (!res.ok) {
    console.error("subscriptionsv2.get", res.status, await res.text());
    throw new HttpError(502, "google_api_failed");
  }
  return (await res.json()) as SubscriptionV2;
}

Deno.serve(async (req) => {
  try {
    if (req.method !== "POST") throw new HttpError(405, "method_not_allowed");
    const authorization = req.headers.get("Authorization");
    if (!authorization) throw new HttpError(401, "not_signed_in");

    const url = Deno.env.get("SUPABASE_URL")!;
    const userClient = createClient(url, Deno.env.get("SUPABASE_ANON_KEY")!, {
      global: { headers: { Authorization: authorization } },
      auth: { persistSession: false },
    });
    const { data: { user } } = await userClient.auth.getUser();
    if (!user) throw new HttpError(401, "not_signed_in");
    const admin = createClient(url, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!, {
      auth: { persistSession: false },
    });

    const body = await req.json().catch(() => ({})) as {
      productId?: unknown;
      purchaseToken?: unknown;
      refresh?: unknown;
    };

    let tokens: string[];
    if (body.refresh === true) {
      // Tokens stay valid with Google until 60 days after expiry.
      const since = new Date(Date.now() - 60 * 24 * 3600 * 1000).toISOString();
      const { data, error } = await admin
        .from("subscriptions")
        .select("purchase_token")
        .eq("user_id", user.id)
        .eq("platform", "android")
        .neq("state", "SUPERSEDED")
        .or(`expires_at.is.null,expires_at.gt."${since}"`);
      if (error) throw error;
      tokens = (data ?? []).map((r) => r.purchase_token as string);
    } else {
      if (
        typeof body.purchaseToken !== "string" || body.purchaseToken.length < 10 ||
        body.purchaseToken.length > 4096 ||
        typeof body.productId !== "string" || !PRODUCTS.has(body.productId)
      ) {
        throw new HttpError(400, "bad_request");
      }
      tokens = [body.purchaseToken];
    }

    if (tokens.length > 0) {
      const accessToken = await googleAccessToken();
      const account = await sha256Hex(user.id);
      for (const token of tokens) {
        const sub = await getSubscription(accessToken, token);
        const line = sub?.lineItems?.find((l) => PRODUCTS.has(l.productId));
        if (!sub || !line) {
          if (body.refresh === true) continue;
          throw new HttpError(400, "invalid_purchase");
        }
        // Bought while signed in to another TodaySet account.
        const obfuscated = sub.externalAccountIdentifiers?.obfuscatedExternalAccountId;
        if (obfuscated && obfuscated !== account) throw new HttpError(409, "other_account");
        const { data: existing } = await admin
          .from("subscriptions")
          .select("user_id")
          .eq("purchase_token", token)
          .maybeSingle();
        if (existing && existing.user_id !== user.id) throw new HttpError(409, "other_account");

        const expiries = (sub.lineItems ?? [])
          .map((l) => l.expiryTime)
          .filter((t): t is string => !!t)
          .sort();
        const { error } = await admin.from("subscriptions").upsert({
          purchase_token: token,
          user_id: user.id,
          platform: "android",
          product_id: line.productId,
          base_plan_id: line.offerDetails?.basePlanId ?? null,
          state: sub.subscriptionState,
          expires_at: expiries.at(-1) ?? null,
          auto_renewing: line.autoRenewingPlan?.autoRenewEnabled ?? false,
          test_purchase: sub.testPurchase !== undefined,
          linked_purchase_token: sub.linkedPurchaseToken ?? null,
          updated_at: new Date().toISOString(),
        });
        if (error) throw error;
        // A resubscribe or plan change replaces the old purchase.
        if (sub.linkedPurchaseToken) {
          await admin
            .from("subscriptions")
            .update({ state: "SUPERSEDED", updated_at: new Date().toISOString() })
            .eq("purchase_token", sub.linkedPurchaseToken)
            .eq("user_id", user.id);
        }
      }
    }

    const { data: rows, error } = await admin
      .from("subscriptions")
      .select("state, expires_at")
      .eq("user_id", user.id)
      .gt("expires_at", new Date().toISOString());
    if (error) throw error;
    const until = (rows ?? [])
      .filter((r) => ENTITLED.has(r.state as string))
      .map((r) => r.expires_at as string)
      .sort()
      .at(-1) ?? null;
    return json({ plusUntil: until });
  } catch (e) {
    if (e instanceof HttpError) return json({ error: e.code }, e.status);
    console.error("verify-purchase", e);
    return json({ error: "server_error" }, 500);
  }
});
