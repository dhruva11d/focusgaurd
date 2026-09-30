# FocusGuard — Screens & UI Reference

A complete description of every screen in the app as currently implemented —
purpose, layout, content, and visual treatment. Reflects the "Liquid Glass" /
Pearl Iris redesign, not the app's original Material-default appearance.

## Visual design language

- **Palette — "Pearl Iris."** Pearl Mist (`#F4F5F8`) background, Deep Ink
  (`#202434`) primary text, Slate Mist/Silver Slate muted text. One brand
  accent — Soft Iris (`#6875D8`) — used for every interactive element; no
  second competing hue. Lavender Blue and Misty Sky are atmosphere-only
  (background glow, occasional secondary emphasis). Muted Coral is defined
  but not used anywhere yet. Semantic colors (secure green, pending amber,
  violation coral-red, offline gray) are reserved strictly for state and
  never used decoratively. Dark mode (Appearance → Dark) carries the same
  roles onto a near-black base.
- **Background.** Every screen sits on `AmbientBackground`: a heavily
  sky photograph (`main bg.png`, the same image on every screen) with two
  faint, slowly drifting procedural glow blobs layered on top for motion.
  In dark mode the photo is skipped and the procedural glow runs at full
  strength instead. The drift slows further ("calm") during an active
  focus session, and freezes entirely if the OS "reduce motion"
  accessibility setting is on.
- **Glass material.** `GlassSurface` is the one implementation every glass
  element builds on — backdrop blur, translucent white fill with a
  top-edge highlight, hairline border, soft shadow sitting outside the
  blur (never inside it). `HeroCard` is the same recipe in the "smoky
  navy" Midnight Ink → Slate Blue gradient, reserved for the one primary
  object per screen (the countdown timer, the shared session surface).
  `ColoredGlassCard` is the vivid variant — an Iris → Lavender diagonal
  gradient with an organic asymmetric radius and a soft light-catching
  highlight — used sparingly for one or two "bold" cards per screen, never
  a repeated per-item treatment.
- **Typography.** Jost (geometric sans-serif), three weights only
  (400/500/600). The countdown timer gets its own 64px tabular-figure
  style — the single largest, strongest text in the app. Other "big
  number" moments (a day's total, an all-time stat) use a distinct 40px
  style, deliberately smaller than the timer so nothing else competes
  with it. Section labels are sentence case, never uppercase.
- **Motion.** A one-shot fade + 14px settle-in (`FadeSlideIn`) plays once
  per screen on its primary content block when a screen first appears —
  never per list item, never repeating. Buttons scale to ~97–98% on
  press. Everything is skipped under the OS reduced-motion setting.
- **Cards vs. lists.** Only a screen's single most important object gets
  card treatment (the hero timer, one colored accent card). Everything
  else — participant rosters, history, settings — is a plain
  hairline-separated list. Host/participant dashboards are
  exception-oriented: quiet grouped counts for normal states, color and
  emphasis reserved for whoever actually needs attention (e.g. a
  violation), never a uniformly-colored grid.
- **Dialogs.** `GlassDialog` (not the stock Material `AlertDialog`) — a
  28–32px-radius glass surface on a soft dark scrim, text-only actions
  colored by semantic role rather than a solid red button.

## Navigation structure

```
/onboarding                    → Onboarding (first launch only)
/mode-selection                 → Mode Selection (Personal vs Community)

Personal Mode (MainShell — floating pill bottom nav, 3 tabs):
/                               → Home            ┐
  (History tab)                 → Session History ├─ same shell, IndexedStack
  (Settings tab)                 → Settings        ┘
/session/setup                  → Session Setup
/session                        → Focus Session (single route, 5 internal states)
/settings/sensor-diagnostics    → Sensor Diagnostics (dev-only)

Community Mode:
/community                      → Community Home
/community/create               → Create Room
/community/join                 → Join Room
/community/waiting-room         → Waiting Room
/community/session              → Community Session
/community/history              → Community History
```

Root back-button behavior: system Back on any non-Focus tab inside
`MainShell` returns to the Focus tab first; only from there does Back exit
the app. Every pushed sub-screen (Create Room, Join Room, Waiting Room, the
Focus Session flow, etc.) pops back to where it was pushed from, standard
Android back-stack behavior.

## Screens

### 1. Onboarding (`/onboarding`)

First-launch only (gated by a persisted flag, checked before the first
frame — never shown again). A 3-slide `PageView` on the ambient background:

- **Slide 1** — "Place your phone face-down": explains starting a session
- **Slide 2** — "Pick it up, and we'll know": explains the alarm
- **Slide 3** — "Calls always get through": explains the call exemption

Each slide: a large soft accent-colored circular icon glow, then a
`FadeSlideIn`'d title + body (replays on every slide change). Pill-shaped
page-progress dots at the bottom (the active dot stretches into a longer
pill). "Skip" text button top-right; "Next"/"Get Started" primary button
at the bottom. Both Skip and Get Started finish onboarding and go to Mode
Selection.

### 2. Mode Selection (`/mode-selection`)

Shown once after onboarding (and reachable again via Settings → "Switch
focus mode"). A single choice screen:

- "Choose your focus mode" section label
- Two `GlowActionTile`s (vivid Iris→Lavender colored-glass cards, an
  organic blob radius, icon + title + subtitle + chevron), wrapped in one
  `FadeSlideIn`:
  - **Personal** — "Focus privately on your own."
  - **Community** — "Focus together with a class, group, or team."

Choosing Personal goes straight to Home (no network call). Choosing
Community goes to Community Home.

### 3. Home (`/`) — Personal Mode, Focus tab

The landing screen, root of `MainShell`'s Focus tab. Top to bottom:

- **AppBar** — "FocusGuard"
- **Today card** — one `ColoredGlassCard` (Iris→Lavender gradient, white
  text): "Today", the day's total focused time in the 40px hero-stat
  style, "focused" beneath it
- **Start/Resume button** — directly below the card (the doc-mandated
  "reach the primary action almost immediately" placement): "Start Focus
  Session," or "Resume Session" + an arrow icon if a session is already
  running. The Today card + this button are wrapped together in one
  `FadeSlideIn` entrance.
- **"Recent sessions" header** — section label + "View all" link, which
  switches the shell to the History tab rather than pushing a second route
  to the same content
- **Recent sessions list** — last 5 sessions, most recent first, plain
  hairline-separated rows (icon, duration, relative date, violation count
  if any)
- **Empty state** — "No sessions yet" when there's no history

### 4. Session Setup (`/session/setup`)

Duration picker before starting a session:

- AppBar — "New Focus Session"
- "Focus duration" label + `DurationPicker` — glass pill chips (15 / 25 /
  45 / 60 min + "Custom"), the custom option revealing a large minute
  readout and a slider (1–180 min)
- Pre-selects whatever duration was last used, or the default set in
  Settings
- Bottom: "Start Focus Session" primary button

### 5. Focus Session (`/session`)

One route, five internal states that cross-fade between each other (never
more than one subtle transition at a time). No AppBar on the two states
that actually run monitoring — the doc's "dedicated focus environment"
should carry no navigation chrome; leaving is always through the confirmed
End Session path, never a bare back arrow. Background motion (the ambient
drift) is slowed to its "calm" pace once a session is actually running.

**a) Placement ("Get Ready")** — waiting for the phone to be placed
face-down. Rotation icon, "Place your phone face-down" heading,
instructional subtext, a small status line ("Waiting for placement…" /
"Stabilizing…" or a sensor-failure message), "Cancel" text button.

**b) Active Focus** — the main countdown, wrapped in a one-shot
`FadeSlideIn`:
- `HeroCard` containing a thin unboxed 220×220 progress ring around the
  remaining time in the 64px tabular-figure timer style — the single
  strongest visual element in the app
- A `PhoneVisualization` (secure state) below the card
- "Monitoring" / "Monitoring unavailable" status + subtext
- "End Session" secondary button → `GlassDialog` confirmation ("Keep
  Going" / "End Session")

**c) Violation** — the phone was picked up mid-session (a looping alarm —
audio + vibration — is already sounding). Warning icon, "Your phone was
picked up" in the violation color, remaining time, "Place your phone
face-down to resume" instruction, the same End Session action tinted with
the violation color. Nothing else on screen turns red — only this
message.

**d) Completion** — session ended, naturally or early. A one-shot
fade+scale check/stop icon, "Session Complete" or "Session Ended Early,"
focused duration, violation count if any — deliberately quiet, no
celebration effects. "Done" button back to Home.

**e) No Active Session** (idle fallback) — if this route is opened without
a session running: a message + "Back to Home" button.

### 6. Session History (`/history`) — Personal Mode, History tab

Reached via Home's "View all" or the shell's History tab:

- **All-time stats** — one `FadeSlideIn`'d `HeroCard` holding the single
  hero number (total focus time, 40px hero-stat style) plus a quiet
  hairline-separated list of secondary stats below it (sessions,
  completed, interrupted, average length, longest uninterrupted,
  violations, call exemptions) — color appears only on Interrupted/
  Violations when they're nonzero, never on the rest
- **"Recent sessions"** section label, then the full session list below it
  (same row style as Home's, every stored session, newest first,
  scrollable)
- **Empty state** — "No focus sessions yet. Start your first session to
  build your history." + a "Start Focus" button

### 7. Settings (`/settings`) — Personal Mode, Settings tab

Sectioned, cardless list — the lowest visual intensity in the app,
deliberately:

- **Appearance** — System/Light/Dark segmented button
- **Focus** — default session duration, the same `DurationPicker` as
  Session Setup, persists immediately on change
- **Notifications** — "Silence notifications during focus," shown
  differently per device capability: hidden (unavailable), a "Grant
  Access" prompt (permission needed), or a working switch (available)
- **Mode** — "Switch focus mode" row → Mode Selection
- **Developer** (debug builds only) — "Sensor Diagnostics" link
- **About** — app name + one-line description, shield icon

### 8. Community Home (`/community`)

The fork between creating and joining a room:

- AppBar — "Community," a "Switch to Personal" icon action
- "Focus together." headline + "Share a room, stay accountable." subtext
- One `GlowActionTile` (vivid colored-glass card) — "Create a room" — the
  single primary action, wrapped with the headline in one `FadeSlideIn`
- Two quiet rows below it (icon + title/subtitle + chevron, no glass, no
  glow — deliberately plainer so they don't compete with Create a Room):
  "Join a room" and "History"

### 9. Create Room (`/community/create`)

A focused form:

- AppBar — "New Room"
- "Room name" label + glass text field
- "Your name" label + glass text field (pre-filled from a persisted
  display name if one exists)
- "Focus duration" label + `DurationPicker`
- "Create Room" primary button (disabled until both fields are filled)

Creating a room does not start a session — it only creates the room; the
duration chosen here is carried forward to "Start Session" on the Waiting
Room.

### 10. Join Room (`/community/join`)

Even simpler than Create Room:

- AppBar — "Join Room"
- "Room code" label + a centered, letter-spaced 6-digit numeric field
  (numeric keyboard, digits-only, no character counter)
- "Your name" label + glass text field
- "Join Room" primary button

No QR scanning is built yet — the 6-digit code is the only join path.

### 11. Waiting Room (`/community/waiting-room`)

Pre-session coordination, reached after creating or joining a room:

- AppBar — the room's name, a close (×) icon back to Community Home
- Centered "ROOM CODE" label + the 6-digit code in large letter-spaced
  display type
- "Participants" section label, then a pull-to-refresh list of everyone in
  the room (icon — star for host, person for everyone else — name, and
  "Host"/"Participant" role label)
- **Empty state** — "No one here yet."
- **Host only** — a "Start Session" primary button pinned to the bottom
- **Non-host devices** silently poll in the background and are
  auto-navigated to the Community Session screen the moment the host
  starts it — no manual refresh needed to notice.

### 12. Community Session (`/community/session`)

Where the shared countdown lives, for everyone in the room:

- AppBar — the room's name
- A `FadeSlideIn`'d `HeroCard`: "Focus is active," the shared countdown in
  the same 64px timer style (computed from the session's authoritative
  end time, not an independently-started local clock — every device
  reaches the same instant), and this device's own monitoring status line
  underneath (Preparing / Secured / Violation / Resuming, matching
  Personal Mode's states)
- **Host only**, below the hero card:
  - "End Session" secondary button (violation-tinted) → `GlassDialog`
    confirmation with host-specific copy ("This will end the community
    session for all participants")
  - "Participants" section label + an exception-oriented dashboard: a
    quiet line of grouped counts ("4 Focused, 1 Preparing"), an emphasized
    "⚠ 1 violation" line only if one exists, then a plain list of
    everyone else (name + status, color only on whoever's in violation)
- **Participants** (non-host) see only their own countdown and status —
  never a dashboard of everyone else.

### 13. Community History (`/community/history`)

This device's own past community sessions, separate from Personal Mode's
history:

- AppBar — "Community History"
- Pull-to-refresh list: room name, date + duration, and an outcome label
  (color appears only on an abnormal outcome, e.g. a violation count)
- **Empty state** — "No community sessions yet. Your completed community
  sessions will appear here."

### 14. Sensor Diagnostics (`/settings/sensor-diagnostics`) — dev-only

Raw accelerometer/gyroscope values and calculated physical state, per
channel, in plain Material list cards — intentionally outside the Liquid
Glass system entirely (default `Scaffold`, no `AmbientBackground`). Not
user-facing; reached only through the debug-only Settings entry.

## Shared components reference

| Component | Role |
|---|---|
| `AmbientBackground` | The blurred photo + procedural glow every screen sits on; also owns system status/nav-bar icon contrast |
| `GlassSurface` | The base glass material recipe (blur, fill, border, highlight, shadow) |
| `HeroCard` | The one dark "smoky navy" primary object per screen (timer, shared session) |
| `ColoredGlassCard` | The vivid Iris→Lavender accent card, used sparingly |
| `GlowActionTile` | A big tappable choice built on `ColoredGlassCard` (Personal/Community, Create a Room) |
| `PrimaryActionButton` / `SecondaryActionButton` | The app's two button styles — glass pill, press-scale feedback |
| `GlassTextField` | Text input styled as a glass recess, external label above it |
| `GlassDialog` | Confirmation dialogs — glass surface, soft scrim, text-only actions |
| `DurationPicker` | Preset pill chips + custom slider, shared by Session Setup, Create Room, and Settings |
| `FloatingPillNav` | `MainShell`'s bottom tab bar — one glass pill holding all tab items |
| `FadeSlideIn` | The one-shot entrance animation for a screen's primary content |
| `PhoneVisualization` | The phone-state icon (waiting/stabilizing/secure/call/violation) |
| `Hairline` | The near-invisible list-row separator |
| `SectionLabel` | Sentence-case section headings (never uppercase) |

## Cross-cutting patterns

- Haptic feedback on: Start/Resume Session, End Session confirm, onboarding
  Skip/Get Started/Next, duration-chip selection, Settings toggle changes
- Cross-fade transitions between the Focus Session's 5 internal states
- One-shot `FadeSlideIn` entrance on each screen's primary content, never
  a repeating or per-item animation
- Reduced-motion (OS accessibility setting) freezes the ambient background
  drift and skips every entrance animation app-wide
- Exception-oriented state display everywhere a list of people/records
  exists — quiet by default, color/emphasis reserved for what actually
  needs attention
- System status-bar and navigation-bar icon contrast tracks light/dark
  mode automatically via `AmbientBackground`
