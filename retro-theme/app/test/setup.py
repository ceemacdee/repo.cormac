"""python3 setup.py <folder>: a stand-in for the private icons, one plain square that opens Settings, and a small wallpaper."""
import os, plistlib, struct, sys, zlib

out = sys.argv[1]; os.makedirs(out, exist_ok=True)
chunk = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", 60, 60, 8, 2, 0, 0, 0)) + chunk(b"IDAT", zlib.compress((b"\0" + bytes((40, 90, 200)) * 60) * 60)) + chunk(b"IEND", b"")
open(os.path.join(out, "wallpaper.png"), "wb").write(png)
clip = dict(PayloadType="com.apple.webClip.managed", PayloadIdentifier="retro.theme.test.one", PayloadUUID="8E0C6E43-8D0A-4D6B-9F0D-3C3F6E0C5A11", PayloadVersion=1, Label="Test", URL="App-prefs://", Icon=png, FullScreen=True, IsRemovable=True)
plistlib.dump(dict(PayloadType="Configuration", PayloadVersion=1, PayloadIdentifier="retro.theme.test", PayloadUUID="8E0C6E43-8D0A-4D6B-9F0D-3C3F6E0C5A12", PayloadDisplayName="Test icons", PayloadContent=[clip]), open(os.path.join(out, "icons.mobileconfig"), "wb"))
