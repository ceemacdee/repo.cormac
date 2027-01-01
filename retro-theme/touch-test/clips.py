"""python3 clips.py <out.mobileconfig> [WebClips folder]: plain icons that each open another app in a different way, to see what every way looks like.

iOS 27 drops TargetApplicationBundleIdentifier from a profile a person installs, so no icon here uses it. "Direct" is the kind of icon that names
the app itself; a profile can't make one, so it is put straight into the simulator."""
import os, plistlib, struct, sys, uuid, zlib

def png(colour):
    chunk = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
    return b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", 120, 120, 8, 2, 0, 0, 0)) + chunk(b"IDAT", zlib.compress((b"\0" + bytes(colour) * 120) * 120)) + chunk(b"IEND", b"")

ways = [  # name, colour, link, full screen
    ("Link", (230, 190, 20), "App-prefs://", True),
    ("LinkPlain", (160, 30, 190), "maps://", False),
    ("Through", (20, 170, 190), "ios6theme://open?id=com.apple.mobilecal", True),
]
made = lambda name: str(uuid.uuid5(uuid.NAMESPACE_URL, "retro.clips." + name)).upper()
clips = []
for name, colour, link, full in ways:
    c = dict(PayloadType="com.apple.webClip.managed", PayloadIdentifier="retro.clips." + name, PayloadUUID=made(name), PayloadVersion=1, PayloadDisplayName=name,
             Label=name, URL=link, Icon=png(colour), FullScreen=full, IsRemovable=True, Precomposed=True, IgnoreManifestScope=True)
    clips.append(c)
plistlib.dump(dict(PayloadType="Configuration", PayloadVersion=1, PayloadIdentifier="retro.clips", PayloadUUID=made("all"), PayloadDisplayName="Ways", PayloadContent=clips), open(sys.argv[1], "wb"))
if len(sys.argv) > 2:
    place = os.path.join(sys.argv[2], "Direct.webclip"); os.makedirs(place, exist_ok=True); open(os.path.join(place, "icon.png"), "wb").write(png((200, 30, 30)))
    plistlib.dump(dict(ApplicationBundleIdentifier="com.apple.MobileAddressBook", ApplicationBundleVersion=1, ClassicMode=False, ConfigurationIsManaged=False, ContentMode="UIWebClipContentModeRecommended",
                       FullScreen=True, IconIsPrecomposed=True, IconIsScreenShotBased=False, IgnoreManifestScope=False, IsAppClip=False, Orientations=0, ScenelessBackgroundLaunch=False,
                       Title="Direct", WebClipStatusBarStyle="UIWebClipStatusBarStyleDefault", RemovalDisallowed=False), open(os.path.join(place, "Info.plist"), "wb"))
