# Input

Read this before adding or changing controls, or when a key or tap goes to the wrong place.

## Actions and order

- Input action names are in `GAME_ACTION` (`game/game_actions.lua`) and, for the debug keys,
  `DEBUG_ACTION` (`main/debug/debug_actions.lua`), globals set up in the render script. Use
  `action_id == GAME_ACTION.TOUCH`, never `hash("touch")`. To add or rename an action, change it there
  and in `game/game.input_binding`; the names of debug actions start with `debug_`. An unknown name
  stops with an error.
- `main.script` takes input focus again in `late_update`, so it stays first in line for input.
  `diag_info.gui` and `log_view.gui` sit on the same game object, so their keys do too.
  Other scripts just acquire focus as usual. Scripts on one game object get input in the order
  they're listed in the collection, so `log_view` and `diag_info` get it before `main.script`.
  They all get it, even if one returns true. That only keeps input from other objects, so the
  proxy is on its own object, behind `main`.

## Devices and sticks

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
