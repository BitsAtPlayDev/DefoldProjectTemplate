# Defold project

Created from DefoldProjectTemplate. Verified with engine 1.14.2 on macOS.

## Project layout and conventions

- `main.script` loads `game/game.collection` through a collection proxy (`main:/game_scenes#game`), so the
  game has its own world and its time can be stopped on its own. The log, the diagnostics and the
  camera stay in `main`. Messages between the two need the full address (`game:/...`, `main:/...`);
  `post_mgr` works across both. `go.*` functions can't reach objects in the other world.
- `game/game.render_script` defines the globals `lout`, `inspect`, `fmt`, `ffmt`, `IS_EDITOR`
  and `IS_DEBUG` (needs `script.shared_state = 1`). The user's additions are marked `--[[ DAG ]]`.
- Where a module goes:
  - `game_api/`: what a game's scripts call but don't edit. `main` needs these files too.
  - `main/`: what a game never calls or edits. A game sends messages instead (`MAIN_MSG_ID`).
  - `main/debug/`: displays and modules only for developing.
  - `dev/`: the unit tests and `defold.py`, which aren't part of the game.
  - `util/`: optional helpers that work on their own (`lout`, `inspect`).
- Log with `lout(...)` rather than `print`.
- In debug builds `lout` also keeps the last 200 lines in `main/debug/log_buffer.lua`, which
  `main/debug/log_view.gui_script` shows on screen (top right). Only `lout` messages appear there.
- For events between unrelated objects, use the globals `post_mgr` (`game_api/post_manager.lua`) and
  `GAME_MSG_ID` (`game/game_message_ids.lua`), also set up in the render script. Add new IDs to that
  file. System messages that suit any game are in `MAIN_MSG_ID` (`main/main_message_ids.lua`)
  instead, and work the same way. Call `post_mgr.add_receiver(GAME_MSG_ID.X)` in `init` and `post_mgr.remove_receiver(GAME_MSG_ID.X)`
  in `final`, send with `post_mgr.msg(GAME_MSG_ID.X, data)`, and receive in `on_message`. Ordinary
  `msg.post` is fine between parents and children.
- `main.script` takes input focus again in `late_update`, so it stays first in line for input.
  `diag_info.gui` and `log_view.gui` sit on the same game object, so their keys do too.
  Other scripts just acquire focus as usual. Scripts on one game object get input in the order
  they're listed in the collection, so `log_view` and `diag_info` get it before `main.script`.
  They all get it, even if one returns true. That only keeps input from other objects, so the
  proxy is on its own object, behind `main`.
- To pause from a game's script, send `MAIN_MSG_ID.TOGGLE_PAUSE`, never call `main/game_pause.lua`:
  Poki wouldn't be told that play has stopped. Code in `main/` uses `game_pause.set(reason, true)` and
  `false`. The game runs again when no reason is left. It works through the proxy, so `update` still
  runs, with `dt` at 0. The game gets no input while paused, so it can miss the release of a key held
  at that moment.
  In debug builds, `.` runs a paused game for one frame and `/` for 15 (`STEP_FRAMES` in
  `main.script`); hold the key to repeat. The first press only pauses. Keys held during a step
  reach the game. `main/debug/pause_info.gui_script` shows the reason and the frames stepped at the
  bottom of the screen, also in debug builds only.
- Input action names are in `GAME_ACTION` (`game/game_actions.lua`) and, for the debug keys,
  `DEBUG_ACTION` (`main/debug/debug_actions.lua`), globals set up in the render script. Use
  `action_id == GAME_ACTION.TOUCH`, never `hash("touch")`. To add or rename an action, change it there
  and in `game/game.input_binding`; the names of debug actions start with `debug_`. An unknown name
  stops with an error.
- Which GUI is drawn over which is set in one place, `game/assets/ui/gui_render_order.lua` (the
  global `GUI_RENDER_ORDER`), from the debug displays at 15 to the pause menu at 12. Add a game's own GUIs
  there, from 1 to 11, and call `gui.set_render_order(GUI_RENDER_ORDER.X)` in `init`. It works across
  the two worlds: a GUI in the scene with a lower number is drawn under the pause menu and the fade.
- `game/assets/ui/pause_menu.gui` has the pause button (top right) and the menu, with Resume,
  Restart, Music and Sounds. Each game can change how they look there. It sits on the `main` object, because a paused
  scene gets no input, and that also keeps taps on its buttons from the game. It only sends
  `MAIN_MSG_ID.TOGGLE_PAUSE` or `RESTART_GAME` and opens or closes on `MAIN_MSG_ID.PAUSE_CHANGED`
  (`{is_paused, is_stepping}`), which `main.script` sends for the player's own pause only (reason
  "player", also from P). While stepping, the menu stays closed. Clicks and
  taps on its buttons are kept from the game whatever their action is called, except `multitouch`: a
  game that reads that still gets the finger that taps the pause button. The menu has no gamepad or
  arrow key control.
- A scene is a collection that `main.script` loads and unloads as a whole. The template has one, `game`.
  To add one, make a collection with its own name, and add a collection proxy for it to
  `game/game_scenes.go`, whose id is the scene's name. `main` needs no change. Which scene comes
  first is `first_scene` under `[game]` in `game.project`.
- To change scenes, send `post_mgr.msg(MAIN_MSG_ID.CHANGE_SCENE, { scene = "game", data = { level = 3 } })`
  from any script. The new scene gets `MAIN_MSG_ID.SCENE_STARTED` (`{scene, data}`), after `init` and
  before its first `update`; register for it in `init`. It is always sent, with an empty `data` when
  nothing was passed. Objects created later miss it. To start the current scene over with the same data, send `MAIN_MSG_ID.RESTART_GAME`, or press
  R in a debug build. There is no "back"; a game with many screens and stacked popups should use
  Monarch (https://github.com/britzl/monarch) instead.
- On a change every script of the old scene gets `final`, and variables at the top of a file start
  over. Values in Lua modules are not reset, sounds keep playing, and the player's own pause ends; any
  other pause reason goes along to the new scene. The scene gets no input until the change is done, and
  a second change asked for in the meantime is ignored. Scripts must call `post_mgr.remove_receiver` in
  `final`, or the next `init` stops with "duplicate receiver url".
- Changing leaves one frame without a scene to draw, which showed as a flicker. The wait is needed:
  without it a restart reuses the old scripts, with the old values in their variables. The comment at
  "changing scenes" in `main.script` explains it. `main/screen_fade.gui_script` hides the flicker with
  a short fade to the background color, `scene_fade_time` long.
- Settings a game may want to change go under `[game]` in `game.project`, rather than in the code in
  `main/`. `game.properties` defines them for the editor.
- Save values with `game_save.set(game_save.PROGRESS, "high_score", 1200)` and read them with
  `game_save.get(game_save.PROGRESS, "high_score", 0)` (`game_api/game_save.lua`), from any script. The
  other section is `SETTINGS`; `game_save.clear(section)` empties one and keeps the other. It saves by
  itself, at most once a second and when the game closes. In debug builds the saved values and the
  path are logged at the start. To start fresh on the Mac, delete
  `~/Library/Application Support/<Save Name>/save`. `save_name` (`game.project`, under Game) must be
  different for each game.
- Poki: its SDK copies `localStorage` and `IndexedDB` to the cloud for logged-in players, without any
  calls, up to 1 MB compressed (https://sdk.poki.com/accounts.html, read 2026-12-31). In a browser our
  save is in `IndexedDB` (checked), so it should work unchanged. Check that with the real SDK.
- Each sound component also needs its Group set, to `music` or `effects`, for the buttons in the
  pause menu that turn them off (`game_sound.set_group_on(game_sound.MUSIC, false)`). The choice is
  saved.
  Start music with `game_sound.play_music("name")`, not `play_effect`: it replaces the music that is
  playing, carries on through a restart, and goes on during a pause at `paused_music_volume`
  (`game.project`, under Game), while effects stop. `placeholder_music` was generated for this template, so there is
  no license to mind; `game.script` starts it.
- Play sound effects with `game_sound.play_effect("name")` (`game_api/game_sound.lua`), from any script.
  The names are the component ids in `game/game_sounds.collection`, which has an `effects` and a
  `music` object. Each function looks only in its own object, so a new sound must go in the right one.
  In debug builds, a name that isn't there gives an error with the line that asked for it;
  `main.script` does that check at the end of the frame. The collection is in `main`, so sounds carry
  on when the game is unloaded. Silence everything with `game_sound.set_silent(reason, true)`, for
  ads. `main.script` pauses the sounds with the game; Defold alone keeps playing them. When
  checking with `sound.get_peak`, note that it freezes at its last value once nothing is playing.
  Heard by the user: on Android, sound stops by itself when the app is in the background or the
  screen is off, and then carries on; in Chrome it starts at the first click (Defold does this by
  itself) and stops when the tab is hidden. It keeps playing when another app is in front of the
  desktop build or of a visible browser window.
- `sample_frame_count = 512` in `game.project` shortens the wait before a sound is heard: in a
  browser from about 75 to 43 ms. At 384 and 256 there were gaps in the sound. If a slow device
  crackles, try 1024. No crackling on the Pixel 7 when the user plays, also with music. They heard it
  only while the computer was taking screenshots of the phone over adb.
- If sound comes late, check the output first. A Bluetooth speaker added about 240 ms, and in a
  browser Defold then also lengthens its own queue. On the Mac's own speaker it was instant.
- `game_api/input_device.lua` tracks whether the player is using the keyboard, mouse, touch or a
  gamepad, from the engine's `action.source`. `main.script` passes it every input and sends
  `MAIN_MSG_ID.INPUT_DEVICE_CHANGED` (`{device}`) on a change; read `input_device.current` in
  `init`. It starts as "keyboard" until the first input, on phones too. A press or click switches
  at once; the mouse must travel `MOVE_DISTANCE` (40 pixels) with no other input in between, so a
  bump doesn't.
- For menus and other one-step controls, use `game_api/stick_presses.lua` instead of `action.pressed`, which
  needs a stick push past 90% and can fire several times for one push. For smooth movement, use
  `action.value`. In `game.input_binding`, list a stick after any button or D-pad with the same
  action, or the engine (1.14.2) may not report the stick's return.
- Engine bug in Android apps (1.14.2): a gamepad's sticks, triggers and D-pad also arrive as mouse
  movement (`action_id == nil`, `source` "mouse") that jumps to the top left corner. Game code that
  follows the pointer must ignore it. `input_device` counts only clicks as the mouse there.
- Poki: `main/poki_calls.lua` holds everything Poki is told, and only `main.script` uses it. A game
  sends `MAIN_MSG_ID.GAMEPLAY_STARTED` when the player starts to play and `GAMEPLAY_STOPPED` when they
  die, finish or go to a menu, always before `RESTART_GAME` or `CHANGE_SCENE`. Pausing and resuming
  are reported without the game. There is an ad break on Resume, on every `RESTART_GAME`, and on
  `CHANGE_SCENE` with `ad_break = true`, which is only for the way into play, never to a menu. For a
  reward, send `SHOW_REWARD_AD` after `GAMEPLAY_STOPPED`; `REWARD_AD_DONE` says whether to give it,
  and after that the game sends `GAMEPLAY_STARTED` if play goes on. During a break the game is paused,
  silent and without input.
- Poki is strict about the order of these calls, and the user wants a wrong order to be an error. It is
  one in debug builds; release builds put it right. The rules are at
  https://sdk.poki.com/sdk-documentation.html and https://sdk.poki.com/new-requirements.
- The Poki SDK itself isn't included. Without it the calls only go to the log ("poki: ..."), and an ad
  takes half a second in debug builds. When a game is ready for it, add
  `https://github.com/defold/extension-poki-sdk/archive/refs/tags/4.1.1.zip` (or newer) to the
  dependencies in `game.project`; no code needs to change. Project > Build Poki HTML5 in the editor then
  opens the game in the Poki Inspector, which lists the calls and shows test ads.
- The Inspector's warning `rewrite_query_params` is not from our code when the game is served by the
  editor: its web server forwards `/html5` to `/html5/index.html` and drops what follows the `?`, which
  Poki's SDK checks for. The user checked that it is gone when the Inspector opens the page directly:
  `https://inspector.poki.dev/?game=external-http://localhost:<port>/html5/index.html`, with the port
  from `.internal/editor.port`. Look into it only if it shows up for a game uploaded to Poki.
- Tried with the real SDK 4.1.1 on 2027-01-01, in a copy of the template: loading finished (the
  extension reports it), start, pause, resume with and without an ad, and restart arrive in the right
  order, and the game is silent and ignores P during an ad. Not tried: reward ads and cloud saving.
  After a restart, `GAMEPLAY_STARTED` waits for the first input, because `game.script` sends it then.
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
- Before the first run in a new project, and after changing the window size or the monitor, run
  `python3 dev/tools/defold.py place_window` (macOS, editor open). Runs from the editor then open at the
  right edge of the main screen, centered vertically, where the user can see them; without it
  the window opens in the center, behind their other windows. It writes `--config=defos.view_x` and
  `view_y` to the editor's Engine Arguments preference, which each project keeps in `.editor_settings`
  (not committed). Bundles don't use it and open centered. Don't put the position in `game.project`,
  where it would apply to every build.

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
python3 dev/tools/defold.py screenshot
```

Close the game when finished, since the bridge lets programs control it:

```bash
python3 dev/tools/defold.py stop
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

## Unit tests

DefTest 2.9.0 (Telescope). With the editor open:

```bash
python3 dev/tools/defold.py test
```

It points `main_collection` in `game.project` at `dev/test/test.collection` for one build and run,
then puts it back. If a run is interrupted before that, any `dev/tools/defold.py` command repairs
the line. To add tests, write `dev/test/test_<name>.lua` like `dev/test/test_post_manager.lua`
and register it in `dev/test/test.script`. Tests suit Lua modules; check scripts, drawing and input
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

## Android phone

Build the package as above. USB debugging must be on. `adb` comes with the Android SDK.

```bash
adb install -r <file>.apk
```

```bash
adb shell monkey -p com.example.todo -c android.intent.category.LAUNCHER 1
```

- After installing, wait about 3 seconds and start the game only if it isn't already in front.
  Starting it straight away crashed it once.
- `com.example.todo` is Defold's default package name, used because `game.project` doesn't set
  one. A game needs its own, as `package` under `[android]`.
- Screenshot: `adb exec-out screencap -p > file.png`, saved outside the project.
- The Automation Bridge works there too: `adb forward tcp:58001 tcp:8001`, then
  `G="http://127.0.0.1:58001/automation-bridge/v2"`. Afterwards run
  `adb forward --remove tcp:58001`.
- `lout` output doesn't reach logcat; use the on-screen log.
- Two-finger gestures and turning the phone need a person.

## HTML5

```bash
curl -sS -X POST "$B/command/build-html5"
```

The command can also open the build in the user's desktop browser (seen by the user).
The editor serves it at `$B/html5/`. Real mouse and
keyboard input works in Claude's built-in browser (confirmed by the user).

- `dev/tools/defold.py` and the Automation Bridge do not work here (the game logs
  `debug web server is unavailable`). Use the browser for screenshots and input.
- `print` output goes to the browser console, not the editor console.
- If the build fails with "unknown luaJIT command or jit.* modules not installed", restart the editor. Its
  unpacked tools were gone from the temporary folder after it had been open for days (macOS probably
  cleans them up), and a restart fixed it. Desktop runs still worked.
- Claude's built-in browser: drag (release position) and wheel registered, but instant
  clicks and key taps did not. Events dispatched from JavaScript with a delay between
  down and up did register (mouse press, Space hold). Repeated key presses closer than
  about 1 second apart were dropped (only the first arrived); with 1.2 s between them
  they all registered. That is too slow for a quick double tap in the browser here.
- Show the browser pane before judging the frame rate; a hidden page is slowed to about 31 a second.
- A browser that was already open when a gamepad was plugged in may not see it. Quit the browser
  completely and reopen it.
- To simulate a gamepad, replace `navigator.getGamepads` and send a `gamepadconnected` event. When
  releasing a stick, pass through halfway; jumping straight to the center once hid a bug.

## Other endpoints

- `$B/openapi.json`: the endpoints this editor version supports. The API is experimental, so check here if a call fails.
- `$B/ref?q=go.animate`: search the API docs.
- `$B/preview/main/main.collection`: PNG of the editor's view of a scene, not of the running game. Save it with `curl -o`.

Known issue: in Brave with Shields on, fullscreen draws the game too large (shifted toward
the lower right) because the reported screen size is wrong. Turning Shields off for
localhost fixes it. `game/assets/ui/web_page_theme.css` (set as `html5.cssfile`) caps the fullscreen canvas to the
view to handle this; the user confirmed it fixes fullscreen in Brave.

## Workflow

- Develop and test on the desktop build.
- Regularly build for HTML5 too and run it in a browser to check it still behaves correctly,
  not only that it builds: look at the screen, check the console, and try the inputs.

## Rules

- Do not edit anything in `.internal/` or `build/`.
- Ask before using `/eval` (it runs code inside the editor and needs `.internal/editor.token`). Never print the token.
