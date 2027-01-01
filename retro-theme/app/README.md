# iOS 6 lock screen and control centre

An iPhone app. `App.swift` is the iPhone side (Face ID, battery, brightness, volume, torch, music),
`index.html` is both screens, and `.github/workflows/ios6-app.yml` builds an unsigned app on GitHub's Mac.

The pictures are not in this public repository. They go in `retro-theme/my-app/`, which Git ignores:
`art/` (wallpaper, control centre, button states, 17 battery levels, `config.js` with the carrier name)
and the app icon. They are added to the built app afterwards, before it is signed and installed.

## Without signing in to Apple

`ashell/` runs the same page inside a-Shell or a-Shell mini (free, App Store), so nothing is signed or renewed.
`python3 ashell/pack.py <art folder> iOS6.pyz` makes one file. In a-Shell, `python3 iOS6.pyz` installs it and adds the
`ios6` command (`ios6 control` for the control centre). Holding the clock for two seconds goes back to a-Shell.
Music buttons need the shortcuts `Play Pause`, `Next Song` and `Previous Song` there. Problems are written to
`ios6-log.txt` in a-Shell's folder. `ashell/test/` is a stand-in for a-Shell that
`.github/workflows/ios6-ashell.yml` runs in the iPhone simulator.

## What it can and cannot do

- iOS does not let any app replace the real Lock Screen or Control Centre. This is a second lock screen and a
  second control centre that open like an app.
- **Slide to unlock** asks for Face ID, then goes to the Home Screen. It guards nothing: if iOS can't ask at all, twice, it opens.
- **The battery** appears on the lock screen while the iPhone charges.
- **Work directly:** brightness, volume, torch, AirPlay, screen mirroring, play, pause and skip in Apple Music, timer,
  alarm, calculator, camera.
- **Need a one-step shortcut each,** because iOS lets only Shortcuts change them. Name them exactly:
  `Airplane`, `AirDrop`, `Wi-Fi`, `Mobile Data`, `Bluetooth`, `Hotspot`, `VPN`, `Rotation`, `Focus`, `Record`, `Remote`,
  `Appearance`. iOS does not tell apps whether these are on, so the button shows what it was last set to.

## Checking it

`node retro-theme/app/pictures.mjs <folder> <output folder>` makes pictures for the real Lock Screen: `0.jpg` is
plain and `1.jpg` to `17.jpg` show the battery from empty to full.
