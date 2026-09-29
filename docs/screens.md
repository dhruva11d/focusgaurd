# FocusGuard — Screens & Features Reference

Reference inventory of every screen/page in the app, for use when applying a
new UI design pattern. Covers purpose, states, and key elements per screen —
not visual styling, which is what the new design pattern will define.

## Navigation structure (7 routes)

```
/onboarding                    → Onboarding (first launch only)
/                               → Home
/session/setup                  → Session Setup
/session                        → Focus Session (single route, 5 internal states)
/history                        → Session History
/settings                       → Settings
/settings/sensor-diagnostics    → Sensor Diagnostics (dev-only)
```

## Screens

### 1. Onboarding (`/onboarding`)

First-launch only, shown once (gated by a persisted flag — never shown again
after it's completed). A 3-slide `PageView`:

- **Slide 1**: "Place your phone face-down" — explains starting a session
- **Slide 2**: "Pick it up, and we'll know" — explains the alarm
- **Slide 3**: "Calls always get through" — explains the call exemption

**Elements**: full-screen icon + title + body text per slide, dot
page-indicator, "Skip" button (top-right), "Next"/"Get Started" button
(bottom). Both Skip and Get Started finish onboarding and navigate to Home.

### 2. Home (`/`)

The landing screen after onboarding. Sections top to bottom:

- **AppBar**: "FocusGuard" title, settings gear icon (top-right)
- **Today card**: primary-colored card showing today's total focused time
  (e.g. "45m focused")
- **Recent sessions header**: "Recent sessions" label + "View all" link →
  History
- **Recent sessions list**: last 5 sessions (most recent first), each a card
  row with a status icon (check = completed, stop = cancelled), duration,
  relative date/time, and a violation-count badge if any
- **Empty state**: "No sessions yet" when there's no history
- **Bottom button**: "Start Focus Session" (or "Resume Session" + arrow icon
  if a session is already running) — full-width filled button

### 3. Session Setup (`/session/setup`)

Duration picker before starting a session:

- Title: "New Focus Session"
- **Preset chips**: 15 / 25 / 45 / 60 min + "Custom"
- **Custom mode**: reveals a large duration label + a slider (1–180 min)
- Pre-selects whatever duration was last used or set as default in Settings
- **Bottom button**: "Start Focus Session"

### 4. Focus Session (`/session`)

One route, 5 internal states that cross-fade between each other based on
session status.

**a) Placement ("Get Ready")** — shown while waiting for the phone to be
placed face-down
- Rotation icon, "Place your phone face-down" heading, instructional subtext
- Status line: either a small spinner + "Waiting for placement…" /
  "Stabilizing…", or an error message if sensors fail
- "Cancel" text button (bottom)

**b) Active Focus** — main countdown screen
- Large circular progress ring (220×220) with remaining time text in the
  center (e.g. "18:32")
- "Monitoring" / "Monitoring unavailable" status label + subtext
- "End Session" outlined button (with confirmation dialog: "Keep Going" /
  "End Session")

**c) Violation** — shown when the phone is picked up mid-session (alarm is
sounding: looping audio + vibration)
- Alert-styled screen prompting the user to place the phone back down
- Also has the "End Session" action

**d) Completion** — shown when a session ends, either naturally or early
- "Session Complete" or "Session Ended Early" heading
- Summary: focused duration, violation count if any
- A way back to Home

**e) No Active Session (idle fallback)** — if this route is opened without a
session running
- Message + "Back to Home" button

### 5. Session History (`/history`)

Full history, reached via Home's "View all":

- **All-time stats card**: total focus time, total sessions, completed,
  interrupted, average length, longest uninterrupted streak, total
  violations, total call exemptions (wrapped chip-style stat pairs)
- **Full session list** below it: same row style as Home's recent list, but
  every stored session (newest first), scrollable
- **Empty state**: "No sessions yet"

### 6. Settings (`/settings`)

Sectioned list:

- **Appearance**: System/Light/Dark segmented button
- **Focus**: default session duration — same preset-chips + custom-slider
  control as Session Setup, persists immediately on change
- **Notifications**: "Silence notifications during focus" — shown
  differently per device capability: hidden (unavailable), a "Grant Access"
  prompt (permission needed), or a working switch (available)
- **Developer** (debug builds only): link to Sensor Diagnostics
- **About**: app name + one-line description, shield icon

### 7. Sensor Diagnostics (`/settings/sensor-diagnostics`) — dev-only

Raw accelerometer/gyroscope values per channel, for debugging detection —
not user-facing, won't need real design polish but exists in the app.

## Cross-cutting UI patterns already in place

- Haptic feedback on: Start/Resume Session, End Session confirm, onboarding
  Skip/Get Started, Settings toggle/duration changes
- Cross-fade transitions between the 5 Focus Session states
- Consistent card-based list rows for session records (icon + duration +
  date + violation badge)
- Material 3 theming (light/dark/system), `ColorScheme`-driven — no
  hardcoded colors currently
