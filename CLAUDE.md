# Defold project

Created from DefoldProjectTemplate. Verified with engine 1.14.2 on macOS.

## Read first, when the work touches it

These files hold the details, so this one stays short. They are not loaded by themselves.

| Before working on | Read |
|---|---|
| Scenes, pausing, the pause menu, GUI order, anything in `main/` | `dev/docs/scenes_and_pausing.md` |
| Controls, touch, gamepads | `dev/docs/input.md` |
| Sounds and music | `dev/docs/sound.md` |
| Poki calls, ads, cloud saving | `dev/docs/poki.md` |
| Sending input to the running game, the on-screen log, the diagnostics | `dev/docs/testing.md` |
| Bundles, Android, HTML5 and browsers | `dev/docs/builds.md` |

Put new details there too. Add to this file only what every chat needs.

## Where things go

- Where a module goes:
  - `game_api/`: what a game's scripts call but don't edit. `main` needs these files too.
  - `main/`: what a game never calls or edits. A game sends messages instead (`MAIN_MSG_ID`).
  - `main/debug/`: displays and modules only for developing.
  - `dev/`: the unit tests, `defold.py` and `dev/docs/`, which aren't part of the game.
  - `util/`: optional helpers that work on their own (`lout`, `inspect`).
- `main/` shouldn't need changes while making a game. Settings a game may want to change go under
  `[game]` in `game.project`, rather than in the code there. `game.properties` defines them for the editor.
- `main` and the game scene are separate worlds: `main.script` loads `game/game.collection` through a
  collection proxy. Messages between them need the full address (`game:/...`, `main:/...`), and `go.*`
  functions can't reach objects in the other world. `post_mgr` works across both.

## Conventions

- `game/game.render_script` defines the globals `lout`, `inspect`, `fmt`, `ffmt`, `IS_EDITOR`
  and `IS_DEBUG` (needs `script.shared_state = 1`). The user's additions are marked `--[[ DAG ]]`.
- Log with `lout(...)` rather than `print`. Only `lout` messages appear in the on-screen log.
- For events between unrelated objects, use the globals `post_mgr` (`game_api/post_manager.lua`) and
  `GAME_MSG_ID` (`game/game_message_ids.lua`), also set up in the render script. Add new IDs to that
  file. System messages that suit any game are in `MAIN_MSG_ID` (`main/main_message_ids.lua`)
  instead, and work the same way. Call `post_mgr.add_receiver(GAME_MSG_ID.X)` in `init` and `post_mgr.remove_receiver(GAME_MSG_ID.X)`
  in `final`, send with `post_mgr.msg(GAME_MSG_ID.X, data)`, and receive in `on_message`. Ordinary
  `msg.post` is fine between parents and children.
- Use `GAME_ACTION.X` (`game/game_actions.lua`) for input actions, never `hash("x")`. Add an action there and in
  `game/game.input_binding`.
- Set a GUI's drawing order with `GUI_RENDER_ORDER` (`game/assets/ui/gui_render_order.lua`), 1 to 11 for a
  game's own GUIs.
- To pause, send `MAIN_MSG_ID.TOGGLE_PAUSE`, never call `main/game_pause.lua`. While paused, `update` still
  runs, with `dt` at 0.
- To change scenes, send `MAIN_MSG_ID.CHANGE_SCENE` (`{scene, data}`), and to start over,
  `MAIN_MSG_ID.RESTART_GAME`. Values in Lua modules are not reset by either.
- Send `MAIN_MSG_ID.GAMEPLAY_STARTED` when the player starts to play, and `GAMEPLAY_STOPPED` when play ends,
  always before `RESTART_GAME` or `CHANGE_SCENE`. A wrong order is an error in debug builds.
- Play sounds with `game_sound.play_effect("name")` and `game_sound.play_music("name")`
  (`game_api/game_sound.lua`). Each sound component needs its Group set to `effects` or `music`.
- Save values with `game_save.set(game_save.PROGRESS, "high_score", 1200)` and read them with
  `game_save.get(game_save.PROGRESS, "high_score", 0)` (`game_api/game_save.lua`), from any script. The
  other section is `SETTINGS`; `game_save.clear(section)` empties one and keeps the other. It saves by
  itself, at most once a second and when the game closes. In debug builds the saved values and the
  path are logged at the start. To start fresh on the Mac, delete
  `~/Library/Application Support/<Save Name>/save`. `save_name` (`game.project`, under Game) must be
  different for each game.
- Keep the boilerplate functions in `game/assets/scripts/game.script`; the user wants them
  there as a starting point. Don't tidy them away.
- In scripts, keep event functions in the order the engine calls them: `init`, `final`, then
  `on_input`, `fixed_update`, `update`, `late_update`, `on_message`, `on_reload`. Give each
  section a `------...--- name` header comment.
- The camera component in `main/main.collection` (orthographic, auto fit, z -1 to 1) sets the
  view. Convert clicks with `camera.screen_xy_to_world(action.screen_x, action.screen_y)`.
- On desktop, the DefOS extension (2.8.7) sizes and centers the window from `[defos]`
  `view_width` and `view_height` in `game.project`, before the window is shown. Keep them equal
  to the `[display]` size.

## Compile and run through the editor

Before the first run in a new project, and after changing the window size or the monitor, run
`python3 dev/tools/defold.py place_window` (macOS, editor open). Runs from the editor then open at the
right edge of the main screen, centered vertically, where the user can see them; without it
the window opens in the center, behind their other windows. It writes `--config=defos.view_x` and
`view_y` to the editor's Engine Arguments preference, which each project keeps in `.editor_settings`
(not committed). Bundles don't use it and open centered. Don't put the position in `game.project`,
where it would apply to every build.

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

Take a screenshot of the running game (debug builds). It prints the PNG's path; add a file name to save
a copy there:

```bash
python3 dev/tools/defold.py screenshot
```

Close the game when finished, since the Automation Bridge lets programs control it:

```bash
python3 dev/tools/defold.py stop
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

## Other endpoints

- `$B/openapi.json`: the endpoints this editor version supports. The API is experimental, so check here if a call fails.
- `$B/ref?q=go.animate`: search the API docs.
- `$B/preview/main/main.collection`: PNG of the editor's view of a scene, not of the running game. Save it with `curl -o`.

## Workflow

- Develop and test on the desktop build.
- Regularly build for HTML5 too and run it in a browser to check it still behaves correctly,
  not only that it builds: look at the screen, check the console, and try the inputs.

## Rules

- Do not edit anything in `.internal/` or `build/`.
- Ask before using `/eval` (it runs code inside the editor and needs `.internal/editor.token`). Never print the token.
