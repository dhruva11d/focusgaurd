// Sends a "session started" push to every participant of a room when the
// host starts a session. Triggered by a Supabase Database Webhook on
// public.community_sessions (INSERT and UPDATE). Only current members get
// it; the host who started the session does not, and nothing is sent when
// a session ends, a member leaves, or an account is deleted.
//
// Secret required: FIREBASE_SERVICE_ACCOUNT — the full JSON key downloaded
// from Firebase (Project settings → Service accounts → Generate new private
// key), set with `supabase secrets set FIREBASE_SERVICE_ACCOUNT="$(cat key.json)"`.

const SUPABASE_URL = Deno.env.get("SUPABASE_URL")!;
const SERVICE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
const serviceAccount = JSON.parse(Deno.env.get("FIREBASE_SERVICE_ACCOUNT")!);
const FCM_URL =
  `https://fcm.googleapis.com/v1/projects/${serviceAccount.project_id}/messages:send`;

Deno.serve(async (req) => {
  const payload = await req.json();
  const session = payload.record;
  const previous = payload.old_record;

  // Only the transition into "active" notifies anyone.
  if (session?.status !== "active" || previous?.status === "active") {
    return new Response("ignored", { status: 200 });
  }

  const members = await rest(
    `room_members?room_id=eq.${session.room_id}&role=eq.participant&select=user_id`,
  );
  const userIds = members.map((m: { user_id: string }) => m.user_id);
  if (userIds.length === 0) {
    return new Response("no members", { status: 200 });
  }

  const tokens = await rest(
    `device_tokens?user_id=in.(${userIds.join(",")})&select=token`,
  );
  if (tokens.length === 0) {
    return new Response("no devices", { status: 200 });
  }

  const [room] = await rest(`rooms?id=eq.${session.room_id}&select=name`);
  const roomName = room?.name ?? "Your room";
  const accessToken = await googleAccessToken();

  let delivered = 0;
  for (const { token } of tokens) {
    const res = await fetch(FCM_URL, {
      method: "POST",
      headers: {
        Authorization: `Bearer ${accessToken}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        message: {
          token,
          notification: {
            title: "Focus session started",
            body: `${roomName} is focusing now. Open FocusGuard to join.`,
          },
          // Routing data only — never a room code. The app opens to
          // Community, and membership is what lets the user in.
          data: { type: "session_started", room_id: session.room_id },
          android: { priority: "HIGH" },
        },
      }),
    });

    if (res.ok) {
      delivered++;
      continue;
    }
    const body = await res.text();
    // FCM says this token is dead (app uninstalled, token rotated) — drop it
    // so we stop trying.
    if (body.includes("UNREGISTERED") || body.includes("INVALID_ARGUMENT")) {
      await fetch(
        `${SUPABASE_URL}/rest/v1/device_tokens?token=eq.${encodeURIComponent(token)}`,
        {
          method: "DELETE",
          headers: restHeaders(),
        },
      );
    }
  }

  return new Response(JSON.stringify({ delivered }), {
    headers: { "Content-Type": "application/json" },
  });
});

function restHeaders(): Record<string, string> {
  return {
    apikey: SERVICE_KEY,
    Authorization: `Bearer ${SERVICE_KEY}`,
    "Content-Type": "application/json",
  };
}

async function rest(path: string): Promise<any[]> {
  const res = await fetch(`${SUPABASE_URL}/rest/v1/${path}`, {
    headers: restHeaders(),
  });
  if (!res.ok) {
    throw new Error(`REST ${path} failed: ${res.status}`);
  }
  return await res.json();
}

// Exchanges the service account for a short-lived OAuth token with the
// Firebase Messaging scope, via a signed JWT (RS256).
async function googleAccessToken(): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  const header = base64url(JSON.stringify({ alg: "RS256", typ: "JWT" }));
  const claims = base64url(
    JSON.stringify({
      iss: serviceAccount.client_email,
      scope: "https://www.googleapis.com/auth/firebase.messaging",
      aud: "https://oauth2.googleapis.com/token",
      iat: now,
      exp: now + 3600,
    }),
  );
  const unsigned = `${header}.${claims}`;

  const key = await crypto.subtle.importKey(
    "pkcs8",
    pemToBytes(serviceAccount.private_key),
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const signature = await crypto.subtle.sign(
    "RSASSA-PKCS1-v1_5",
    key,
    new TextEncoder().encode(unsigned),
  );
  const assertion = `${unsigned}.${bytesToBase64url(new Uint8Array(signature))}`;

  const res = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion,
    }),
  });
  const json = await res.json();
  if (!res.ok) {
    throw new Error(`Google token exchange failed: ${JSON.stringify(json)}`);
  }
  return json.access_token;
}

function base64url(text: string): string {
  return bytesToBase64url(new TextEncoder().encode(text));
}

function bytesToBase64url(bytes: Uint8Array): string {
  let binary = "";
  for (const b of bytes) binary += String.fromCharCode(b);
  return btoa(binary).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

function pemToBytes(pem: string): Uint8Array {
  const b64 = pem.replace(/-----[^-]+-----/g, "").replace(/\s/g, "");
  return Uint8Array.from(atob(b64), (c) => c.charCodeAt(0));
}
