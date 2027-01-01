# Brasswork: a glossy early-2010s look for iPhone

Made for an iPhone 13 Pro on iOS 27.3.1, without a jailbreak. It covers all 96 apps in the
screenshots, including both folders. All icons and wallpapers here are original drawings. They are
not Apple's iOS 6 artwork or any company's logo, and this theme is not made by Apple.

**Not yet tested on a real iPhone.** Start with the test profile below.

## What is in `dist/`

| File | Icons | What to expect |
|---|---|---|
| `1-test.mobileconfig` | 3 | Calendar, YouTube and Piano, to check both methods work |
| `2-ready.mobileconfig` | 43 | The app's link appears in a published list, so these are the most likely to work |
| `3-try.mobileconfig` | 18 | The link is my best guess; some may not open |
| `4-needs-shortcuts.mobileconfig` | 35 | No link found; each needs a one-step shortcut that you make |
| `wallpaper-lock.png`, `wallpaper-home.png` | | Wallpapers sized for the iPhone 13 Pro |
| `preview-icons.png` | | Every icon, page by page. `?` = profile 3, `S` = profile 4 |

## Install

### 1. Test first
1. Save `1-test.mobileconfig` to the **Files** app on the iPhone and tap it there.
2. Open **Settings > General > VPN & Device Management**, tap the profile, then **Install**.
   iOS says "Not Signed" because the profile is home-made.
3. Tap **Calendar** and **YouTube**. They should open with no banner, maybe after a blank flash.
4. Make the shortcut for **Piano** (see step 3 below), then tap its icon. The Shortcuts app should
   flash up, then Piano opens.

If a prompt appears or an app does not open, stop here and note what you saw.

### 2. Install the ready and try profiles
1. Remove the test profile in **VPN & Device Management**. Its icons go with it.
2. Install `2-ready.mobileconfig`, then `3-try.mobileconfig`, the same way.
3. Tap each new icon once. Delete any that do not open, and keep that app's original icon.

### 3. Add the apps that need a shortcut (optional)
1. In the **Shortcuts** app, tap **+**, add the **Open App** action and choose the app.
2. Name it exactly `Open` plus the name in the list below, for example `Open iDOS 3`.
3. When you have made the ones you want, install `4-needs-shortcuts.mobileconfig`.
4. Delete the icons you did not make a shortcut for.

Names to use after `Open`:
iDOS 3, BetterSleep, SleepStream 2, Google Authenticator, Passwords, MYER one, Beyblade Burst,
Claude Duet, The Rhyme Game, Would You Rather, AdGuard DNS, Reverse Play, LibrariesVic, Pogo Cat,
PvZ, CeX, CommBank, Geometry, Tiny Wings, Earn to Die 2, Stan, Kayo, SBS On Demand, BINGE,
animeKaii, GarageRingtones, BOM Weather, 2FAS Auth, Voice Plus, Spriggy, Zyft, EpsonSmartPanel,
Piano, AusPost, Screen Mirroring.

### 4. Tidy the Home Screen
1. Hold an original icon and choose **Remove App > Remove from Home Screen**.
   **Do not choose Delete App**: that removes the real app and can erase its data. Take extra care
   with the authenticator, password and bank apps.
2. The originals stay in the App Library.
3. Arrange the new icons using `preview-icons.png`. Drag one icon onto another to make the Games
   and Entertainment folders again.
4. Hold the Home Screen, tap **Edit > Customize**, and pick the normal light, full-colour icon style.
   Your current dark style may darken the icons.

### 5. Set the wallpapers
1. Save both wallpapers to Photos.
2. Hold the Lock Screen, tap **+**, choose **Photos**, and pick `wallpaper-lock.png`. Do not zoom.
3. Remove the flashlight and camera buttons so they do not cover the brass handle.
4. Tap **Customize Home Screen**, choose **Photos**, and pick `wallpaper-home.png`.

## Undo
Remove the profiles in **Settings > General > VPN & Device Management**. Then drag the original
apps back from the App Library.

## Limits
- The themed icons do not show red notification badges. Keep the original icon for any app where
  you rely on the badge.
- iOS controls the icon corners, status bar, battery symbol, clock, widgets and unlock gesture.
- The brass handle is part of the picture. Face ID and a swipe up still unlock the phone.

## Names changed
X is Twitter, TV is Videos, Wallet is Passbook, News is Newsstand, Files is iCloud Drive, Shortcuts
is Workflow, BetterSleep is Relax Melodies, Prime Video is Instant Video, PS
App is PlayStation and Drive is Google Drive.

## Links
The published lists are several years old, so even profile 2 may have a few icons that fail. The
likeliest are Snapchat (one reader reported its link stopped working) and Microsoft Authenticator.

## Change icons or names
- **Use your own icons:** put square PNGs in `my-icons/`, named after the `id` in `apps.json`
  (for example `my-icons/camera.png`), then rebuild. The result goes in `my-dist/` and holds only
  your icons. Git ignores both folders, so your icons are not published with this repository.
- **Use your own wallpapers:** put `wallpaper-home.png` and `wallpaper-lock.png` (1170 x 2532) in
  `my-icons/` too.
- **Use icon sheets from an image generator:** paste `sheets/prompt-1.txt`, `-2` and `-3` into it, save
  the three pictures, then run `node retro-theme/sheets.mjs cut 1 <picture>` for each sheet. It fills
  `my-icons/`. Edit `sheets/sheets.json` and run `node retro-theme/sheets.mjs` to change the prompts.
- **Change a name or link:** edit `apps.json`.
- **Rebuild:** run `node retro-theme/build.mjs` (needs Node and Playwright), then reinstall.
