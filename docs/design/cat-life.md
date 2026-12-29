# Idle cat interactions

The four source PNGs per coat remain authoritative. At rest an idle cat must match its existing sprite. Full-body walking, petting and grooming poses own the entire frame. The store, closed notch and GitHub card keep their existing art.

1. **Desktop, black first.** Keep a small, transient motion state for the visible cat. Read the pointer relative to the existing panel, in 96-point sprite coordinates. Let the pupils lead the head and return to center. Distinguish a stroke from a pass over the window. Do not expand the hit target or change clicks, dragging, menus or the reward path.
2. **Room.** Feed the same motion code from the room clock, once per visible resident. Only the nearest eligible cat looks at the pointer. Drop state when the room closes. Avoid extra timers for the room.
3. **Coats.** Calibrate each coat against its own idle sprite. Cache derived art by coat. Keep feet, props and detached markings anchored. Unknown art falls back to the original clip. Compare all 13 coats side by side, including gaze extremes and closed eyes.
4. **Behavior.** One-shot agent cues, bond-dependent attention and occasional looks toward a neighbor share the idle state. Petting, drag and full-body clips take precedence. A gaze or a social cue never earns a reward.

Run unit tests with synthetic time and pointer inputs, then render native previews with isolated data. Compare the original neutral pose, check pupils for trails, and measure rendering cost separately from the full app. Respect Reduce Motion, power saving and hidden panels. No new persisted user data.
