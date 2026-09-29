# On-Device Test Checklist

Manual test scenarios to run on real hardware before considering the app release-ready. Unit/widget tests already cover the logic in isolation — this checklist is for the things only a real device can tell you: sensors, real phone calls, backgrounding, notifications, two devices talking to Supabase at once, and network loss.

Check off each box as you verify it. Notes column is for anything that didn't go as expected.

## 0. Prerequisites

- [ ] `supabase/schema.sql` has been re-run against the Supabase project (picks up the Phase 12 security changes — CHECK constraints, `find_room_by_code`, tightened `rooms` RLS). **This wipes existing rooms/sessions/history data.**
- [ ] At least two physical/emulator devices available, signed in as different (anonymous) identities, for every multi-participant Community Mode scenario below.

---

## 1. Onboarding & Mode Selection

- [ ] Fresh install → boots straight to Onboarding.
- [ ] Completing Onboarding → lands on Mode Selection.
- [ ] Choosing Personal → boots to Home on this and all future launches (until switched).
- [ ] Choosing Community → boots to Community Home on this and all future launches.
- [ ] Switching Personal → Community (and back) persists across an app restart.

## 2. Personal Mode — Focus Session

- [ ] Start a session, place phone face-down → session arms and the countdown starts.
- [ ] Countdown ticks down accurately (spot-check against a stopwatch).
- [ ] Pick the phone up during an active session → violation triggers, alarm sound **and** vibration start.
- [ ] Alarm auto-stops after its max duration if the phone is never placed back down.
- [ ] Place the phone back down during a violation → alarm stops, session resumes from where it left off.
- [ ] Receive a real phone call while the session is active → picking up the phone during the call does **not** trigger a violation.
- [ ] End the call → a fresh pickup (not immediately face-down again) **does** trigger a violation as normal.
- [ ] Pause and resume a session from the UI.
- [ ] End a session early from the UI.
- [ ] Let a session run to natural completion (short duration for testing) → completes cleanly, no lingering alarm/timer.
- [ ] Background the app (home button) during an active session → foreground service keeps monitoring running; violation still triggers correctly while backgrounded.
- [ ] Swipe the app away from recents during an active session → foreground service/notification behavior matches expectations (session either survives or ends gracefully, not silently broken).
- [ ] Session appears correctly in Session History afterward (completed vs. interrupted, violation count, duration).
- [ ] Notification policy / Do Not Disturb toggle behaves as configured in Settings.

## 3. Community Mode — Room Lifecycle

- [ ] Create a room (name + your display name + duration) → lands in the Waiting Room with a 6-digit code shown.
- [ ] A second device joins using that exact code → appears in both devices' rosters (pull-to-refresh or reload to confirm).
- [ ] Joining with a **wrong/nonexistent** code → shows a clear "not found" message, doesn't crash.
- [ ] Joining with the code of a room that's already been **closed/ended** → shows "not found," not stale success.
- [ ] Room name and display name each stop accepting input at their character limit (60 / 40) — client-side `maxLength` should be visibly enforced while typing.
- [ ] Host taps "Start Session" → host navigates to the countdown screen immediately.
- [ ] Non-host device(s) automatically navigate to the countdown screen within a few seconds of the host starting (no manual refresh needed) — verifies the poll-based discovery.
- [ ] Test with 3+ devices in the same room, not just 2, to catch anything that only breaks at higher participant counts.

## 4. Community Mode — Shared Focus Session

- [ ] All devices show the **same** countdown value (±1s), confirming the shared `end_time` rather than independent local timers.
- [ ] On each device independently: placing the phone face-down arms/secures **that device's own** local monitoring.
- [ ] Picking up **one** device during the session triggers the alarm **only on that device** — other participants' devices/screens are unaffected.
- [ ] Placing that device back down resumes it (alarm stops) without affecting anyone else.
- [ ] Receive a real call on one participant's device mid-session → exempt from violation on that device, as in Personal Mode.
- [ ] **Host dashboard**: while participants' devices go through placement → violation → resume, the host's screen reflects each participant's status within ~5s (poll interval), with the correct violation count shown once it's non-zero.
- [ ] Host dashboard does **not** show the host's own row (only other participants).
- [ ] Host ends the session early → all participant devices navigate back to Community Home (or show the ended state) without needing to be manually refreshed.
- [ ] Let a session run to natural completion on all devices → each device publishes `completed` (verify via the host dashboard settling into "Completed" for everyone, or via each device's own History afterward).
- [ ] Background a participant's device mid-session (home button) → its local monitoring/alarm still functions when backgrounded, same as Personal Mode.

## 5. Community Mode — Offline Resilience

- [ ] Mid-session, turn on Airplane Mode on one participant's device. Confirm local monitoring (placement/violation/alarm) keeps working with **zero** dependency on network — it should look completely normal on that device.
- [ ] While that device is offline, trigger a violation on it. Confirm the host dashboard does **not** see the update yet (expected — no network).
- [ ] Turn Airplane Mode back off. Confirm the pending state update lands on the host dashboard shortly after (within the retry window — a few seconds to ~10s depending on when connectivity returned relative to the retry schedule).
- [ ] Repeat the offline test but time it so the countdown reaches **zero while offline** — turn connectivity back on afterward and confirm the `completed` state still eventually lands (this is the specific gap Phase 10 was built to close).
- [ ] With a participant device offline for an extended period (well past the retry budget), confirm the app doesn't crash or hang — it should just silently give up and continue functioning locally.

## 6. Community Mode — History

- [ ] After completing at least one community session, open Community History from Community Home → the session appears with correct room name, date, duration, and outcome.
- [ ] Complete a second session in a different room → both appear, newest first.
- [ ] A session with a mid-session violation shows the correct violation count in its history entry.
- [ ] Pull-to-refresh on the History screen reloads correctly.
- [ ] With no community sessions ever completed on a fresh identity, the screen shows "No sessions yet" rather than an error or blank screen.

## 7. Community Mode — Security / Data Integrity (post schema re-run)

- [ ] "Join Room" still works end-to-end after re-running `schema.sql` — confirms the new `find_room_by_code` RPC path functions correctly, not just the old direct-select path.
- [ ] Attempting to submit a room name or display name at exactly the character limit succeeds; the UI genuinely can't submit anything longer (can't easily test the *server-side* CHECK constraint from the UI alone, since the client already blocks it — that part's effectively covered by code review, not device testing).

## 8. Cross-cutting / Device Lifecycle

- [ ] Force-kill the app (not just background it) mid-session in **both** Personal and Community Mode, then reopen — verify the app doesn't crash on relaunch and behaves reasonably (doesn't silently resume a phantom session it can no longer track).
- [ ] Lock/unlock the screen during an active session in both modes — monitoring should be unaffected.
- [ ] Test on a device with aggressive battery optimization (common on Xiaomi/Huawei/Samsung) — confirm the foreground service survives long enough for a realistic session length, or note if it doesn't.
- [ ] Test on at least two different Android versions/OEM skins if available — background execution behavior varies significantly by manufacturer.
- [ ] Toggle Do Not Disturb / notification permissions off entirely and confirm the app degrades gracefully (no crash, appropriate fallback behavior) rather than assuming permissions are always granted.

---

## Sign-off

| Tester | Date | Build | Result |
|---|---|---|---|
| | | | |
