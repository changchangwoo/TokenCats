# Idle cat interactions

The four source PNGs per coat remain authoritative. At rest an idle cat must match its existing sprite. Full-body walking, petting and grooming poses own the entire frame. The store, closed notch and GitHub card keep their existing art.

1. **Desktop, black first.** Keep a small, transient motion state for the visible cat. Read the pointer relative to the existing panel, in 96-point sprite coordinates. Let the pupils lead the head and return to center. Mouse movement only steers attention. A single click pets the cat, a double click opens sessions. Keep dragging, menus and the reward path intact.
2. **Room.** Feed the same motion code from the room clock, once per visible resident. Only the nearest eligible cat looks at the pointer. Drop state when the room closes. Avoid extra timers for the room.
3. **Coats.** Calibrate each coat against its own idle sprite. Cache derived art by coat. Keep feet, props and detached markings anchored. Unknown art falls back to the original clip. Compare all 13 coats side by side, including gaze extremes and closed eyes.
4. **Behavior.** One-shot agent cues, bond-dependent attention and occasional looks toward a neighbor share the idle state. Petting, drag and full-body clips take precedence. A gaze or a social cue never earns a reward.

Run unit tests with synthetic time and pointer inputs, then render native previews with isolated data. Compare the original neutral pose, check pupils for trails, and measure rendering cost separately from the full app. Respect Reduce Motion, power saving and hidden panels. No new persisted user data.

The bundled coats use the closed eyes from groom frame 3 (frame 8 for black). Overrides fall back to their existing clips because the landmarks are specific to the bundled sheets. Desktop work start, approval and error cues last 1.5 seconds. After the last pointer movement within range, attention lasts 3, 4, 5 or 6 seconds at levels 1–20, 21–50, 51–80 or 81–99. The first tier mostly follows with the eyes. Staying within 65 sprite points triggers a slow blink and nod from level 21. At level 51 the cat also leans, tilts and wags on approach. At level 81 it greets sooner with a deeper tilt and a second tail wag. Full-body clips and dragging interrupt the current gesture. These reactions use the existing bond level, leave gaze geometry unchanged and never award points. Nearby idle residents can glance at one another when the pointer is away.

For unattended verification use `swift test` and a build only. The snapshot script launches the GUI executable and can interrupt the foreground user even with offscreen window coordinates. Use a bitmap CGContext for motion previews.
