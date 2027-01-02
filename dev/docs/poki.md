# Poki

Read this before touching the Poki calls, ads, or a build for Poki.

## The calls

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

## The SDK and the Inspector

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

## Cloud saving

- Poki: its SDK copies `localStorage` and `IndexedDB` to the cloud for logged-in players, without any
  calls, up to 1 MB compressed (https://sdk.poki.com/accounts.html, read 2026-12-31). In a browser our
  save is in `IndexedDB` (checked), so it should work unchanged. Check that with the real SDK.
