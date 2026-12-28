# Defold project template

A starting point for Defold projects that work well with an AI coding assistant such as Claude Code. Verified with Defold 1.14.2 on macOS.

## What's included

- **Automation Bridge** (debug builds): lets a script or an AI assistant take screenshots and send input to the running game. `python3 tools/defold.py screenshot` and `stop` use it.
- **Unit tests** with DefTest: `python3 tools/defold.py test` runs them and prints the report. Tests for `post_manager`, the diagnostic display logic, the on-screen log's message store and its two-finger gestures are included as examples.
- **Window setup** with DefOS: the window opens at the `[display]` size, centered, with no visible jump. A development-only position override is explained in `main/main.script`.
- **Global event passing**: `post_mgr` and `MSG_ID` are set up in the render script, for events between objects that aren't parent and child. New message IDs go in `game/game_message_ids.lua`.
- **Diagnostic display** (debug builds): press the backquote key to show the frame rate in the top left corner. Press again within 1.5 seconds to add Lua and process memory with their change per second, then again for the engine's profiler, then again for the frame rate only. A press after a longer pause turns it off. Frames slower than 50 ms are logged to the console. It lives in `main/diag_info.script`.
- **On-screen log** (debug builds): press backslash, or tap with two fingers near the top of a touch screen, to show the latest `lout` messages in the top right corner. Press again within 1.5 seconds to show only the latest frame's messages, and after a longer pause to turn it off. Scroll with the up and down arrows, or drag with two fingers in the box. Checked on macOS, in a desktop browser and on an Android phone; iOS and mobile browsers are untested. It lives in `main/log_view.gui_script`.
- **Poki SDK placeholder**: `util/poki_bridge.lua` gives you the gameplay start and stop calls and the commercial and rewarded ad breaks, so you can put them in place while developing. The Poki extension isn't included, so for now the calls only log in debug builds and a break takes half a second with no ad. Adding the [Poki SDK extension](https://defold.com/extension-poki-sdk/) as a dependency is meant to connect them in HTML5 builds; that hasn't been tried with this template.
- **Render script globals**: `lout` (logging), `inspect`, `fmt`, `ffmt`, `IS_EDITOR` and `IS_DEBUG`.
- **HTML5 settings**: fit scaling, no branding or fullscreen button, and a stylesheet that keeps the fullscreen canvas inside the view.
- **Desktop bundle**: Project > Bundle in the editor builds a standalone app. The window opens centered and is brought to the front at startup. Checked on macOS with debug and release builds; Windows and Linux are untested. `CLAUDE.md` has the command an AI assistant can use to build one.
- **`CLAUDE.md`**: the project's conventions and the commands for compiling, running, screenshots, tests, HTML5 builds and desktop bundles, so an AI assistant can work in the project without being told each time.

## After copying

1. Set the title in `game.project`.
2. Choose Project > Fetch Libraries.
3. If you change the window size, update the `[display]` and `[defos]` sections in `game.project` together so they match.

## Making a desktop bundle

In the editor choose Project > Bundle and pick your platform. Use a debug bundle while developing: it keeps the Automation Bridge and the diagnostic display. Use a release bundle for the game you ship, which leaves both out.

The window size comes from `[defos]` in `game.project`, so keep it equal to `[display]`. `view_x` and `view_y` stay at -1 (centered). To open the window somewhere else while developing, use the editor's Engine Arguments preference described in `main/main.script`, which affects only your own editor runs and never a bundle.

## Layout

| Folder | Contents |
|---|---|
| `main/` | Entry collection and script, the diagnostic display and the on-screen log. It loads `game/game.collection`. |
| `game/` | The game itself, the render script, input bindings and message IDs. |
| `util/` | `lout`, `inspect`, `post_manager`, the logic behind the diagnostic display and on-screen log, and the Poki bridge. |
| `test/` | Unit tests and the collection that runs them. |
| `tools/` | `defold.py`, the helper script. |
| `web/` | HTML5 stylesheet. |
