# 0004 • Phase 01 presentation boundary

The boot scene owns a stack of UI pages. Each push hides the preceding page and records its focus owner. Pop restores it. Only the foreground World route accepts camera input. Losing focus or opening a modal releases the cursor and suspends probe motion. UI navigation uses Godot's built-in actions. Custom InputMap actions take effect when settings are applied. See [InputMap](https://docs.godotengine.org/en/4.7/classes/class_inputmap.html), [Control](https://docs.godotengine.org/en/4.7/classes/class_control.html) and [AudioServer](https://docs.godotengine.org/en/4.7/classes/class_audioserver.html).

The wizard validates canonical decimal seeds from 0 through signed 64-bit maximum, three whole-number counts of 0–300 with total 150–300, three scenario choices, three shadow tiers and four speed choices. Only the shadow tier affects the development scene. Creation yields between 12 main-thread steps. A cancellation token prevents a pending coroutine from presenting a discarded preview. The amber probe and menu illustration are purely visual. No domain commands, model version, world serialization or replay guarantee exist.

## Local settings v1

Store preferences separately at user://preferences-v1.json. Read at most 8 KiB. Require the complete v1 dictionary and exact action set. Check finite whole numbers and restore integers after JSON parsing. Require boolean switches, unique letter, digit or space bindings, sensitivity 25–250%, text 100–150%, vertical field of view 45–95° and four 0–100% bus levels. Defaults and key names live in game/preferences.gd. Invalid files trigger an on-screen warning and remain untouched until explicit save. Write to a sibling temporary file and check rename success. Cancel restores the entry snapshot. Settings have no migration or rolling backup yet.

The QA runner uses a separate temporary profile and requires the editor feature, a test argument and an output directory. Route assertions mix GUI signals with generated input events. The graphics runner checks window and capture dimensions and saves viewport PNGs. Real devices still need manual testing.
