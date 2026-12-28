# Defold project

Created from DefoldProjectTemplate. Verified with engine 1.14.2 on macOS.

## Project layout and conventions

- `main/main.collection` loads `game/game.collection` through a collection factory in `main.script`.
- `game/game.render_script` defines the globals `lout`, `inspect`, `fmt`, `ffmt`, `IS_EDITOR`
  and `IS_DEBUG` (needs `script.shared_state = 1`). The user's additions are marked `--[[ DAG ]]`.
- Log with `lout(...)` rather than `print`.
- In debug builds `lout` also keeps the last 200 lines in `util/log_buffer.lua`, which
  `main/log_view.gui_script` shows on screen (top right). Only `lout` messages appear there.
- For events between unrelated objects, use the globals `post_mgr` (`util/post_manager.lua`) and
  `MSG_ID` (`game/game_message_ids.lua`), also set up in the render script. Add new IDs to that
  file. Call `post_mgr.add_receiver(MSG_ID.X)` in `init` and `post_mgr.remove_receiver(MSG_ID.X)`
  in `final`, send with `post_mgr.msg(MSG_ID.X, data)`, and receive in `on_message`. Ordinary
  `msg.post` is fine between parents and children.
- `main.script` takes input focus again in `late_update`, so it stays first in line for input.
  It consumes all input while an ad break is pending, and `diag_info.script` sits on the same
  game object. Other scripts just acquire focus as usual.
- All Poki SDK calls go through `util/poki_bridge.lua` (usage notes at the top of the file).
  Call `poki.start_play()` when the player is actually playing and `poki.stop_play()` as soon as
  play ends (death, pause, level end). Request `commercial_break` or `rewarded_break` only after
  stopping; during play it is an error in debug builds. Put what follows a break inside
  `done()`, which runs later, as the script that asked; if that script is deleted first, it is
  skipped. `main.script` calls `poki.update(dt)`, which makes the SDK's break calls. The Poki
  extension is not added yet: without it the calls only log, a break takes half a second in
  debug builds, and debug builds grant rewards. If the SDK's promise fails, input stays
  blocked. To add it, put `https://github.com/defold/extension-poki-sdk/archive/refs/tags/4.1.0.zip`
  in the `game.project` dependencies (check for a newer release first); not tried here.
- Keep the boilerplate functions in `game/assets/scripts/game.script`; the user wants them
  there as a starting point. Don't tidy them away.
- In scripts, keep event functions in the order the engine calls them: `init`, `final`, then
  `on_input`, `fixed_update`, `update`, `late_update`, `on_message`, `on_reload`. Give each
  section a `------...--- name` header comment.
- The camera component in `main/main.collection` (orthographic, auto fit, z -1 to 1) sets the
  view. Convert clicks with `camera.screen_xy_to_world(action.screen_x, action.screen_y)`.
- `game.script` outlines the game area in debug builds (script property `show_game_area`, set on the script component in the editor).
- On desktop, the DefOS extension (2.8.7) sizes and centers the window from `[defos]`
  `view_width` and `view_height` in `game.project`, before the window is shown. Keep them equal
  to the `[display]` size.
- To open the window elsewhere during development, add `--config=defos.view_x=0` and
  `--config=defos.view_y=60` (one per line) to the editor's Engine Arguments preference. Don't put
  them in `game.project`, where they would apply to every build.

## Compile and run through the editor

The Defold editor must be open with this project. Run these from the project root.
The port changes when the editor restarts, so read it each time.

```bash
B="http://127.0.0.1:$(cat .internal/editor.port)"
```

Compile only:

```bash
curl -sS -X POST "$B/command/compile"
```

Compile and run:

```bash
curl -sS -X POST "$B/command/run"
```

Both return JSON with `success` and `issues` (message, file and line on errors).

Read the console, including `print` output from the running game:

```bash
curl -sS "$B/console"
```

## Screenshot the running game (Automation Bridge)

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

Take a screenshot. It prints the PNG's path; add a file name to save a copy there:

```bash
python3 tools/defold.py screenshot
```

Close the game when finished, since the bridge lets programs control it:

```bash
python3 tools/defold.py stop
```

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

The game only reacts to inputs bound in `game/game.input_binding`. Currently: left mouse
(`touch`) and Esc (`quick_exit`), handled by `main/main.script`, and backquote
(`cycle_diag_info`), handled by `main/diag_info.script`; backslash (`cycle_log_mode`), the up and
down arrows (`arrow_up`, `arrow_down`) and multi-touch (`multitouch`), handled by
`main/log_view.gui_script`. The backquote key starts the diagnostic
display (frame rate). A press within `CYCLE_WINDOW` (1.5 s) of the last one moves to the next
display (frame rate and memory, the engine profiler, then back to frame rate); a press after
a longer gap turns it off. Debug builds only.

Backslash or a two-finger tap in the top quarter of the screen shows the on-screen log, with
the same timing rule: the history first, then only the latest frame's messages. The arrows or
a two-finger drag in the box scroll the history. The log takes `arrow_up` and `arrow_down`
only while it shows the history, so use those action names for game arrows too. Its sizes are
constants at the top of the script. Multi-touch can't be sent through the bridge.
Space and the wheel are not bound, so those examples need bindings
added first. See https://github.com/defold/extension-automation-bridge.

## Unit tests

DefTest 2.9.0 (Telescope). With the editor open:

```bash
python3 tools/defold.py test
```

It points `main_collection` in `game.project` at `test/test.collection` for one build and run,
then puts it back. If a run is interrupted before that, any `tools/defold.py` command repairs
the line. To add tests, write `test/test_<name>.lua` like `test/test_post_manager.lua`
and register it in `test/test.script`. Tests suit Lua modules; check scripts, drawing and input
by running the game.

## Desktop bundle

The editor's `/bob` endpoint builds a bundle (it needs the per-session token in
`.internal/editor.token`; read it from the file and never print it). `variant` is `debug`
(has the Automation Bridge and the diagnostic display) or `release`. Put the output outside the
project, for example in a scratch folder:

```bash
curl -sS -X POST "$B/bob" -H "Authorization: Bearer $(cat .internal/editor.token)" \
  -H "Content-Type: application/json" \
  -d '{"options":{"platform":"arm64-macos","variant":"debug","archive":true,"bundle-output":"/path/to/out"},"commands":["build","bundle"]}'
```

For an Android package, use `"platform":"arm64-android","architectures":"arm64-android"` and
add `"bundle-format":"apk"`; `adb install -r <file>.apk` installs it. The build writes
`debug.keystore` and `debug.keystore.pass.txt` to the project root (ignored by git).

Start it with `open -n <path>/DefoldProjectTemplate.app` (add `--stdout file` to keep the log).
Checked on macOS: debug and release both run, with `IS_EDITOR` false. `main.script` calls
`defos.activate()` at startup outside the editor, to bring the window to the front. On macOS the
engine already does that (even `open -g` ends up in front), so the call could not be shown to
matter there; Windows and Linux are untested.

## HTML5

```bash
curl -sS -X POST "$B/command/build-html5"
```

The command can also open the build in the user's desktop browser (seen by the user).
The editor serves it at `$B/html5/`. Real mouse and
keyboard input works in Claude's built-in browser (confirmed by the user).

- `tools/defold.py` and the Automation Bridge do not work here (the game logs
  `debug web server is unavailable`). Use the browser for screenshots and input.
- `print` output goes to the browser console, not the editor console.
- Claude's built-in browser: drag (release position) and wheel registered, but instant
  clicks and key taps did not. Events dispatched from JavaScript with a delay between
  down and up did register (mouse press, Space hold). Repeated key presses closer than
  about 1 second apart were dropped (only the first arrived); with 1.2 s between them
  they all registered. That is too slow for a quick double tap in the browser here.

## Other endpoints

- `$B/openapi.json`: the endpoints this editor version supports. The API is experimental, so check here if a call fails.
- `$B/ref?q=go.animate`: search the API docs.
- `$B/preview/main/main.collection`: PNG of the editor's view of a scene, not of the running game. Save it with `curl -o`.

Known issue: in Brave with Shields on, fullscreen draws the game too large (shifted toward
the lower right) because the reported screen size is wrong. Turning Shields off for
localhost fixes it. `web/theme.css` (set as `html5.cssfile`) caps the fullscreen canvas to the
view to handle this; the user confirmed it fixes fullscreen in Brave.

## Workflow

- Develop and test on the desktop build.
- Regularly build for HTML5 too and run it in a browser to check it still behaves correctly,
  not only that it builds: look at the screen, check the console, and try the inputs.

## Rules

- Do not edit anything in `.internal/` or `build/`.
- Ask before using `/eval` (it runs code inside the editor and needs `.internal/editor.token`). Never print the token.
