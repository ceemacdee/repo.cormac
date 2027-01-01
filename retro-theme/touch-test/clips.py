"""python3 clips.py <out.mobileconfig>: six plain icons that each open another app in a different way, to see what every way looks like."""
import plistlib, struct, sys, uuid, zlib

def png(colour):
    chunk = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
    return b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", 120, 120, 8, 2, 0, 0, 0)) + chunk(b"IDAT", zlib.compress((b"\0" + bytes(colour) * 120) * 120)) + chunk(b"IEND", b"")

WEB = "https://example.com/"
ways = [  # name, colour, link, full screen, the app named in the profile
    ("IdWeb", (200, 30, 30), WEB, True, "com.apple.MobileAddressBook"),
    ("IdPlain", (30, 160, 40), WEB, False, "com.apple.DocumentsApp"),
    ("IdNone", (30, 60, 220), "ios6none://", True, "com.apple.reminders"),
    ("Link", (230, 190, 20), "App-prefs://", True, None),
    ("LinkPlain", (160, 30, 190), "maps://", False, None),
    ("Through", (20, 170, 190), "ios6theme://open?id=com.apple.mobilecal", True, None),
]
made = lambda name: str(uuid.uuid5(uuid.NAMESPACE_URL, "retro.clips." + name)).upper()
clips = []
for name, colour, link, full, app in ways:
    c = dict(PayloadType="com.apple.webClip.managed", PayloadIdentifier="retro.clips." + name, PayloadUUID=made(name), PayloadVersion=1, PayloadDisplayName=name,
             Label=name, URL=link, Icon=png(colour), FullScreen=full, IsRemovable=True, Precomposed=True, IgnoreManifestScope=True)
    if app: c["TargetApplicationBundleIdentifier"] = app
    clips.append(c)
plistlib.dump(dict(PayloadType="Configuration", PayloadVersion=1, PayloadIdentifier="retro.clips", PayloadUUID=made("all"), PayloadDisplayName="Six ways", PayloadContent=clips), open(sys.argv[1], "wb"))
