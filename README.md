# Defold project template

A starting point for Defold projects that work well with an AI coding assistant such as Claude Code. Verified with Defold 1.14.2 on macOS.

## What's included

- **Automation Bridge** (debug builds): lets a script or an AI assistant take screenshots and send input to the running game. `python3 dev/tools/defold.py screenshot` and `stop` use it.
- **Unit tests** with DefTest: `python3 dev/tools/defold.py test` runs them and prints the report. Tests for `post_manager`, the diagnostic display logic, the on-screen log's message store, its two-finger gestures, the input device tracking, the stick presses, pausing, saving, sound and the Poki calls are included as examples.
- **Window setup** with DefOS: the window opens at the `[display]` size, centered, with no visible jump. A development-only position override is explained in `main/main.script`.
- **Global event passing**: `post_mgr` and `GAME_MSG_ID` are set up in the render script, for events between objects that aren't parent and child. New message IDs go in `game/game_message_ids.lua`. System messages that suit any game are in `MAIN_MSG_ID`, from `main/main_message_ids.lua`.
- **Basic controls**: `up`, `down`, `left`, `right` and `primary` work with the keyboard (arrows or WASD, and Space), the mouse (left button for `primary`) and a gamepad (left stick or D-pad, and the bottom button). Scripts use the names in `game/game_actions.lua`, such as `GAME_ACTION.PRIMARY`; the debug keys have theirs in `main/debug/debug_actions.lua`.
- **Clean stick presses**: `game_api/stick_presses.lua` turns a gamepad stick into one press for each push, for menus and other one-step controls.
- **Pausing**: P, or the pause button in the top right corner, pauses the game and opens a menu with Resume, Restart, and buttons that turn the music and the sounds off. Change how it looks in `game/assets/ui/pause_menu.gui`. `main/game_pause.lua` keeps it paused until every reason for it (a menu, an ad) is gone. In debug builds, `.` steps through the paused game one frame at a time, and `/` a quarter of a second, and a message at the bottom of the screen says that it's paused.
- **Scenes and restarting**: `post_mgr.msg(MAIN_MSG_ID.CHANGE_SCENE, { scene = "menu" })` goes to another scene, such as a menu, and can pass data along, which arrives there with `MAIN_MSG_ID.SCENE_STARTED`. `MAIN_MSG_ID.RESTART_GAME` starts the current scene over, for a "Play again" button. The old scene is unloaded completely, so nothing is left over from it, except values kept in Lua modules. A short fade hides the switch. In debug builds, R restarts. The template has one scene, `game`; to add one, add a collection proxy to `game/game_scenes.go`, with the scene's name as its id. The first scene and the length of the fade are set in `game.project`, under Game.
- **Sound**: `game_api/game_sound.lua` plays the sound effects and music in `game/game_sounds.collection` by name, stops them while the game is paused, and can silence them all, for ads. Music is separate: it plays one piece at a time, goes on more quietly during a pause (Paused Music Volume in `game.project`), and can be turned off on its own. The template plays a short placeholder loop, started in `game.script`. A click or touch plays a short click, so you can hear that sound works; the code is in `game.script`, for you to remove when you start on your game.
- **Saving**: `game_api/game_save.lua` remembers values for the next time, such as a high score, with settings and progress kept apart so a game can start over without losing the settings. It saves by itself, on the desktop, on phones and in browsers. The Music and Sounds buttons use it.
- **Ready for Poki**: the game already makes the calls that Poki wants, in the right order, for play starting and stopping, pauses, ad breaks and reward ads. Without the Poki SDK they only go to the log, and an ad is a pause of half a second in debug builds. A call in the wrong order is an error in debug builds. Tried with the real SDK (4.1.1), except for reward ads. See `main/poki_calls.lua`.
- **Input device tracking**: `game_api/input_device.lua` knows whether the player is using the keyboard, mouse, touch or a gamepad, and `MAIN_MSG_ID.INPUT_DEVICE_CHANGED` is sent when they switch, so a game can show matching prompts.
- **Diagnostic display** (debug builds): press the backquote key, or tap with two fingers at the top left of a touch screen, to show the frame rate in the top left corner, with an estimate after it, in parentheses, of what it could be without waiting for the screen (not in browsers or on Windows). Press again within 1.5 seconds to add Lua and process memory with their change per second, then again for the engine's profiler, then again for the frame rate only. A press after a longer pause turns it off. Frames slower than 50 ms are logged to the console. It lives in `main/debug/diag_info.gui_script`.
- **On-screen log** (debug builds): press backslash, or tap with two fingers at the top right of a touch screen, to show the latest `lout` messages in the top right corner. Press again within 1.5 seconds to show only the latest frame's messages, and after a longer pause to turn it off. Scroll with the up and down arrows, or drag with two fingers in the box; a bar along the top or bottom edge means you've reached the oldest or newest message. Checked on macOS, in a desktop browser and on an Android phone; iOS and mobile browsers are untested. It lives in `main/debug/log_view.gui_script`.
- **Render script globals**: `lout` (logging), `inspect`, `fmt`, `ffmt`, `IS_EDITOR` and `IS_DEBUG`.
- **HTML5 settings**: fit scaling, no branding or fullscreen button, and a stylesheet that keeps the fullscreen canvas inside the view.
- **Desktop bundle**: Project > Bundle in the editor builds a standalone app. The window opens centered and is brought to the front at startup. Checked on macOS with debug and release builds; Windows and Linux are untested. `dev/docs/builds.md` has the command an AI assistant can use to build one.
- **`CLAUDE.md`**: the project's conventions and the commands for compiling, running, screenshots and tests, so an AI assistant can work in the project without being told each time. It says when to read the files in `dev/docs/`, which have the details on scenes, input, sound, Poki, testing and builds.

## After copying

1. Set the title in `game.project`, and the Save Name under Game. Each game needs its own Save Name, or they overwrite each other's saves.
2. Choose Project > Fetch Libraries.
3. If you change the window size, update the `[display]` and `[defos]` sections in `game.project` together so they match.

## Making a desktop bundle

In the editor choose Project > Bundle and pick your platform. Use a debug bundle while developing: it keeps the Automation Bridge and the diagnostic display. Use a release bundle for the game you ship, which leaves both out.

The window size comes from `[defos]` in `game.project`, so keep it equal to `[display]`. `view_x` and `view_y` stay at -1 (centered). To open the window somewhere else while developing, use the editor's Engine Arguments preference described in `main/main.script`, which affects only your own editor runs and never a bundle.

## Layout

| Folder | Contents |
|---|---|
| `main/` | Entry collection and script. It loads the scenes listed in `game/game_scenes.go`, and has the fade that hides a change. Making a game shouldn't need changes here. |
| `main/debug/` | Tools for making the game, active only in debug builds: the diagnostic display, the on-screen log and the pause message. |
| `game/` | The game itself, the render script, input bindings and message IDs. In `assets/ui/` are the pause menu and the look of the web page around the game (`web_page_theme.css`), for you to change. |
| `game_api/` | What your game's scripts call but don't edit: messages (`post_manager`), sound, saving, input devices and stick presses. |
| `util/` | Optional helpers that work on their own: `lout` and `inspect`. |
| `dev/docs/` | Details for an AI assistant (or you) on each part of the template. |
| `dev/test/` | Unit tests and the collection that runs them. |
| `dev/tools/` | `defold.py`, the helper script. |
