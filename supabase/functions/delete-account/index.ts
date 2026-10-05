// Deletes the signed-in account. Called by the app with the user's own
// token. Effects, in order:
//   1. Sign-in is blocked immediately (the account is banned).
//   2. Rooms the account hosts are closed. Members lose them silently.
//   3. The account is removed from every roster, shared session list, and
//      push-token table, so other members stop seeing it. Nobody is notified.
//   4. The profile is marked deleted. A scheduled job purges the data
//      permanently after a 6-hour hold (see 006_account_deletion.sql).
//
// Uses the service role key, which is provided to Edge Functions
// automatically. It is never shipped to the app.

import { createClient } from "npm:@supabase/supabase-js@2";

const admin = createClient(
  Deno.env.get("SUPABASE_URL")!,
  Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  { auth: { persistSession: false } },
);

Deno.serve(async (req) => {
  const token = req.headers.get("Authorization")?.replace("Bearer ", "");
  if (!token) {
    return json({ error: "not signed in" }, 401);
  }

  const { data: userData, error: userError } = await admin.auth.getUser(token);
  if (userError || !userData.user) {
    return json({ error: "not signed in" }, 401);
  }
  const uid = userData.user.id;

  // Order matters. The account is banned last, so a failure part-way leaves
  // it signed in and able to retry, instead of banned with nothing left to
  // finish the job. Every step is safe to run again.
  const steps = [
    // Marks the deletion. Keeps the original timestamp on a retry.
    () =>
      admin
        .from("profiles")
        .update({ deleted_at: new Date().toISOString() })
        .eq("id", uid)
        .is("deleted_at", null),
    () => admin.from("rooms").update({ status: "closed" }).eq("host_id", uid),
    () => admin.from("room_members").delete().eq("user_id", uid),
    () => admin.from("participant_sessions").delete().eq("user_id", uid),
    () => admin.from("device_tokens").delete().eq("user_id", uid),
    () => admin.auth.admin.updateUserById(uid, { ban_duration: "876000h" }),
  ];

  for (const step of steps) {
    const { error } = await step();
    if (error) {
      return json({ error: `deletion failed: ${error.message}` }, 500);
    }
  }

  return json({ ok: true }, 200);
});

function json(body: unknown, status: number): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}
