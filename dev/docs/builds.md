# Desktop, Android and browser builds

Read this before building a bundle, or running on a phone or in a browser. `$B` is the editor's address, as in `CLAUDE.md` under "Compile and run through the editor".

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

Known issue: in Brave with Shields on, fullscreen draws the game too large (shifted toward
the lower right) because the reported screen size is wrong. Turning Shields off for
localhost fixes it. `game/assets/ui/web_page_theme.css` (set as `html5.cssfile`) caps the fullscreen canvas to the
view to handle this; the user confirmed it fixes fullscreen in Brave.
