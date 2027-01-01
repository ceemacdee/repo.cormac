# Brasswork: a glossy early-2010s look for iPhone

Made for an iPhone 13 Pro on iOS 27.3.1, without a jailbreak. All icons and wallpapers here are
original drawings. They are not Apple's iOS 6 artwork, and this theme is not made by Apple.

**Not yet tested on a real iPhone.** Start with the 3-icon test below.

## What is in `dist/`

| File | What it does |
|---|---|
| `1-test-3-icons.mobileconfig` | Adds Calendar, Notes and Music, to check it works |
| `2-apple-apps.mobileconfig` | Adds 31 icons for built-in apps |
| `3-popular-apps.mobileconfig` | Adds 17 icons for apps such as Twitter and YouTube |
| `wallpaper-lock.png`, `wallpaper-home.png` | Wallpapers sized for the iPhone 13 Pro |
| `preview-icons.png` | All the icons on one page |

## Install

### 1. Test with three icons
1. Save `1-test-3-icons.mobileconfig` to the **Files** app on the iPhone and tap it there.
2. Open **Settings**. Tap **Profile Downloaded**, or go to **General > VPN & Device Management**.
3. Tap **Install** and enter your passcode. iOS says "Not Signed" because the profile is home-made.
4. Tap each new icon. It should open the app with no Shortcuts banner. You may see a short blank flash.

If a prompt appears or an app does not open, stop here and note what you saw.

### 2. Install the full set
1. In **VPN & Device Management**, remove the test profile. Its three icons go with it.
2. Install `2-apple-apps.mobileconfig`, then `3-popular-apps.mobileconfig`, the same way.
3. Delete icons for apps you do not have. They will not open anything.

### 3. Hide the original icons
1. Hold an original icon and choose **Remove App > Remove from Home Screen**.
   **Do not choose Delete App**: that removes the real app.
2. The originals stay in the App Library.
3. Drag the new icons into place, including four in the dock.
4. Hold the Home Screen, tap **Edit > Customize**, and pick the normal full-colour icon style.

### 4. Set the wallpapers
1. Save both wallpapers to Photos.
2. Hold the Lock Screen, tap **+**, choose **Photos**, and pick `wallpaper-lock.png`. Do not zoom.
3. Remove the flashlight and camera buttons so they do not cover the brass handle.
4. Tap **Customize Home Screen**, choose **Photos**, and pick `wallpaper-home.png`.

## Undo
Remove the profiles in **Settings > General > VPN & Device Management**. Then drag the original
apps back from the App Library.

## Limits
- The themed icons do not show red notification badges.
- iOS controls the icon corners, status bar, battery symbol, clock and unlock gesture.
- The brass handle is part of the picture. Face ID and a swipe up still unlock the phone.

## Links to check first
These app links were not confirmed by the lists I could read: Phone, Messages, Camera, Weather,
Clock, Stocks, Calculator, Game Center, Contacts, Compass, Podcasts, Health, FaceTime, Find iPhone,
Snapchat, Musical.ly, Discord, Amazon and Reddit. The lists behind the other links are several
years old. To check one, type its link from `apps.json` (for example `camera://`) into Safari.

## Change icons or names
- **Use your own icon:** put a square PNG in `my-icons/`, named after the `id` in `apps.json`
  (for example `my-icons/camera.png`).
- **Change a name or link:** edit `apps.json`.
- **Rebuild:** run `node retro-theme/build.mjs` (needs Node and Playwright), then reinstall.
