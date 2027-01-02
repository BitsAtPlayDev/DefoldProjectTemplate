# Sound

Read this before adding or changing sounds or music, or when sound is late or crackles.

## Sounds and music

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
- Each sound component also needs its Group set, to `music` or `effects`, for the buttons in the
  pause menu that turn them off (`game_sound.set_group_on(game_sound.MUSIC, false)`). The choice is
  saved.
  Start music with `game_sound.play_music("name")`, not `play_effect`: it replaces the music that is
  playing, carries on through a restart, and goes on during a pause at `paused_music_volume`
  (`game.project`, under Game), while effects stop. `placeholder_music` was generated for this template, so there is
  no license to mind; `game.script` starts it.

## Delay and crackling

- `sample_frame_count = 512` in `game.project` shortens the wait before a sound is heard: in a
  browser from about 75 to 43 ms. At 384 and 256 there were gaps in the sound. If a slow device
  crackles, try 1024. No crackling on the Pixel 7 when the user plays, also with music. They heard it
  only while the computer was taking screenshots of the phone over adb.
- If sound comes late, check the output first. A Bluetooth speaker added about 240 ms, and in a
  browser Defold then also lengthens its own queue. On the Mac's own speaker it was instant.
