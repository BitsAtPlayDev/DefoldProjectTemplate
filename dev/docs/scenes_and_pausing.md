# Scenes, pausing and GUIs

Read this before changing scenes, pausing, the pause menu or anything in `main/`.

## Scenes

- `main.script` loads `game/game.collection` through a collection proxy (`main:/game_scenes#game`), so the
  game has its own world and its time can be stopped on its own. The log, the diagnostics and the
  camera stay in `main`. Messages between the two need the full address (`game:/...`, `main:/...`);
  `post_mgr` works across both. `go.*` functions can't reach objects in the other world.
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

## Pausing

- To pause from a game's script, send `MAIN_MSG_ID.TOGGLE_PAUSE`, never call `main/game_pause.lua`:
  Poki wouldn't be told that play has stopped. Code in `main/` uses `game_pause.set(reason, true)` and
  `false`. The game runs again when no reason is left. It works through the proxy, so `update` still
  runs, with `dt` at 0. The game gets no input while paused, so it can miss the release of a key held
  at that moment.
  In debug builds, `.` runs a paused game for one frame and `/` for a quarter of a second of game time (`STEP_TIMES` in
  `main.script`); hold the key to repeat. The first press only pauses. Keys held during a step
  reach the game. `main/debug/pause_info.gui_script` shows the reason and the frames stepped at the
  bottom of the screen, also in debug builds only.

## Pause menu and GUI order

- `game/assets/ui/pause_menu.gui` has the pause button (top right) and the menu, with Resume,
  Restart, Music and Sounds. Each game can change how they look there. It sits on the `main` object, because a paused
  scene gets no input, and that also keeps taps on its buttons from the game. It only sends
  `MAIN_MSG_ID.TOGGLE_PAUSE` or `RESTART_GAME` and opens or closes on `MAIN_MSG_ID.PAUSE_CHANGED`
  (`{is_paused, is_stepping}`), which `main.script` sends for the player's own pause only (reason
  "player", also from P). While stepping, the menu stays closed. Clicks and
  taps on its buttons are kept from the game whatever their action is called, except `multitouch`: a
  game that reads that still gets the finger that taps the pause button. The menu has no gamepad or
  arrow key control.
- Which GUI is drawn over which is set in one place, `game/assets/ui/gui_render_order.lua` (the
  global `GUI_RENDER_ORDER`), from the debug displays at 15 to the pause menu at 12. Add a game's own GUIs
  there, from 1 to 11, and call `gui.set_render_order(GUI_RENDER_ORDER.X)` in `init`. It works across
  the two worlds: a GUI in the scene with a lower number is drawn under the pause menu and the fade.
