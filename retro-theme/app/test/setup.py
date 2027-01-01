"""python3 setup.py <folder for the app> <folder for the widget>: stand-ins for the private pictures: a small wallpaper, and 30 plain squares
that open Apple's own apps, some by link and some by ID."""
import json, os, struct, sys, zlib

out, widget = sys.argv[1:3]; os.makedirs(out, exist_ok=True); os.makedirs(os.path.join(widget, "icons"), exist_ok=True)
chunk = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
square = lambda r, g, b, w=60, h=60: b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0)) + chunk(b"IDAT", zlib.compress((b"\0" + bytes((r, g, b)) * w) * h)) + chunk(b"IEND", b"")
for name in ("wallpaper.png", "lock.png"): open(os.path.join(out, name), "wb").write(square(40, 90, 200))
open(os.path.join(widget, "icons", "wallpaper.jpg"), "wb").write(square(70, 110, 120, 338, 550)) # a PNG by another name is fine here
known = [("maps", "TMaps", "maps://", "com.apple.Maps"), ("calendar", "TCalendar", "calshow://", "com.apple.mobilecal"), ("contacts", "TContacts", None, "com.apple.MobileAddressBook"),
         ("reminders", "TReminders", None, "com.apple.reminders"), ("photos", "TPhotos", "photos-redirect://", "com.apple.mobileslideshow"), ("files", "TFiles", "shareddocuments://", "com.apple.DocumentsApp")]
icons = []
for n in range(30):
    i, name, link, app = known[n] if n < len(known) else ("icon%d" % n, "Icon %d" % n, "maps://", "com.apple.Maps")
    icons.append({k: v for k, v in dict(id=i, name=name, link=link, apps=[app]).items() if v})
    open(os.path.join(widget, "icons", i + ".png"), "wb").write(square(60 + n * 37 % 190, 40 + n * 71 % 200, 50 + n * 113 % 200))
json.dump({"size": 60, "names": True, "icons": icons}, open(os.path.join(widget, "layout.json"), "w"))
