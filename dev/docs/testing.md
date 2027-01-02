# Testing the running game

Read this before sending input to the game, or using the on-screen log or diagnostics. `$B` is the editor's address, as in `CLAUDE.md` under "Compile and run through the editor".

## Automation Bridge

The Automation Bridge extension (2.7.0, a dependency in `game.project`) works in debug builds only.
Its server belongs to the running game, not the editor. `POST $B/command/run` returns the
game's address in `target.url` (also logged as `Engine service started on port <port>`).
The port can change on each run.

```bash
G="<target.url>/automation-bridge/v2"
```

Check that it is up:

```bash
curl -sS "$G/health"
```

The commands for a screenshot and for closing the game are in `CLAUDE.md`.

Send input (tried: left click, drag, key tap, key hold, mouse wheel). Bridge coordinates
start at the top-left, while Lua's `action.y` starts at the bottom.

Other forms, used with the same `client_id` and `session_id` as below:
`input/drag?x1=200&y1=500&x2=700&y2=150&duration=1`,
`input/key?keys=%7BKEY_SPACE%7D&hold=1.5`,
`input/wheel?x=480&y=320&steps=3` (negative steps scroll down).

```bash
curl -sS -X POST "$G/input/click?x=480&y=100&client_id=claude&session_id=test"
```

```bash
curl -sS -X POST "$G/input/key?keys=%7BKEY_SPACE%7D&client_id=claude&session_id=test"
```

The game only reacts to inputs bound in `game/game.input_binding`. For games: `up`, `down`,
`left`, `right` (arrows, WASD, the left stick and the D-pad) and `primary` (Space, left mouse and
the bottom gamepad button, X on PlayStation). The left mouse button sends both `touch` and
`primary`, so handle only one of them for a click. Also: left mouse
(`touch`), which only `game.script` uses, for the "Touch!" message and click that show input and
sound work; P (`pause`), period and slash (`debug_step_frame`, `debug_step_far`), R (`debug_restart`) and Esc (`debug_quick_exit`), handled by
`main/main.script`, and backquote (`debug_cycle_diag_info`), handled by
`main/debug/diag_info.gui_script`; backslash (`debug_cycle_log_mode`), the up and down actions (`up`, `down`) and multi-touch (`multitouch`), handled by
`main/debug/log_view.gui_script`. The backquote key starts the diagnostic
display (frame rate). A press within `CYCLE_WINDOW` (1.5 s) of the last one moves to the next
display (frame rate and memory, the engine profiler, then back to frame rate); a press after
a longer gap turns it off. Debug builds only. On a touch screen, a two-finger tap in the top
quarter does the same: on the left half for the diagnostics, on the right half for the log.

Backslash or a two-finger tap at the top right shows the on-screen log, with
the same timing rule: the history first, then only the latest frame's messages. The arrows or
a two-finger drag in the box scroll the history, and a bar along the top or bottom edge marks the
oldest or newest message. The log takes `up` and `down`
only while it shows the history, so the game doesn't get them then. Its sizes are
constants at the top of the script. Two-finger gestures also reach the game: the first finger
lands before the second, so holding it back would delay every touch. Single taps weren't used
because they would clash with a game's corner buttons. Multi-touch can't be sent through the bridge.
The wheel is not bound, so that example needs a binding
added first. See https://github.com/defold/extension-automation-bridge.

To imitate turning a phone, resize the desktop window:

```bash
curl -sS -X PUT "$G/screen?width=360&height=640"
```

## Debug displays

- In "FPS 60.0 (185)" the second number estimates the rate without any waiting, from the processor time used
  (`os.clock`). It isn't shown in a browser or on Windows, where that time can't be read; not tried on Android.
  Checked with a known amount of work per frame: 4 ms gave 185 and 10 ms gave 95, held at 60. It is too high when the
  graphics chip is the slow part, and too low for an almost empty scene, because sound and other
  threads count too. Another scene gave 250 when held at 120 but 101 with vsync on, so compare scenes
  only at the same settings.
- Without a limit and with vsync off, a Mac still holds the game at twice the monitor's refresh rate (120 at
  60 Hz) once its window is in use: the engine waits in Metal's `nextDrawable` for a free picture. Left
  alone in the background it ran at nearly 500. So benchmark with the time per frame, not the frame rate.
- In debug builds `lout` also keeps the last 200 lines in `main/debug/log_buffer.lua`, which
  `main/debug/log_view.gui_script` shows on screen (top right). Only `lout` messages appear there.
- `game.script` outlines the game area in debug builds (script property `show_game_area`, set on the script component in the editor).
