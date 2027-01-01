"""python3 colours.py <folder>: plain coloured stand-ins for the private pictures, so the test sees them load."""
import os, struct, sys, zlib

out = sys.argv[1]; os.makedirs(out, exist_ok=True)


def png(name, colour, w=39, h=84):
    chunk = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
    rows = (b"\0" + bytes(colour) * w) * h
    with open(os.path.join(out, name), "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0)) +
                chunk(b"IDAT", zlib.compress(rows)) + chunk(b"IEND", b""))


png("wallpaper.jpg", (250, 120, 20)); png("control.jpg", (30, 130, 60))
for n in range(1, 18):
    png("battery-%d.png" % n, (200, 30, 160))
for n in ("airplane airdrop wifi cellular bluetooth hotspot vpn rotation torch record").split():
    png(n + ".png", (40, 60, 220))
for n in ("bright-full", "volume-full", "knob"):
    png(n + ".png", (230, 230, 40))
with open(os.path.join(out, "config.js"), "w") as f:
    f.write("window.ios6config = { carrier: 'Test', locale: 'en-AU' };\n")
