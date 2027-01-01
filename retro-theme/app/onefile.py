"""python3 onefile.py <built.ipa> <private folder> <widget folder> <wallpaper.png> <lock screen.png> <out.ipa>: puts the private pictures into the built
app, so there is one thing to install.

<private folder> has AppIcon60x60@2x.png, @3x.png and art/. <widget folder> is what homescreen.py made."""
import json, os, plistlib, sys, zipfile

built, private, widget, wallpaper, lock, out = sys.argv[1:7]
APP = "Payload/Retro.app/"
WIDGET = APP + "PlugIns/RetroIcons.appex/"
SLIDE = APP + "Extensions/RetroSlide.appex/"
read = lambda *p: open(os.path.join(*p), "rb").read()

files = {APP + name: read(private, name) for name in ("AppIcon60x60@2x.png", "AppIcon60x60@3x.png")}
files.update({APP + "web/art/" + name: read(private, "art", name) for name in sorted(os.listdir(os.path.join(private, "art")))})
files.update({SLIDE + "art/" + name: read(private, "art", name) for name in os.listdir(os.path.join(private, "art")) if name.startswith("battery-") or name in ("wallpaper.jpg", "config.js")})
files[APP + "setup/wallpaper.png"], files[APP + "setup/lock.png"] = read(wallpaper), read(lock)
files[WIDGET + "layout.json"] = read(widget, "layout.json")
files.update({WIDGET + "icons/" + name: read(widget, "icons", name) for name in sorted(os.listdir(os.path.join(widget, "icons")))})

with zipfile.ZipFile(built) as old, zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as new:
    for item in old.infolist():
        assert item.filename.startswith("Payload/") and ".." not in item.filename
        if item.filename not in files and not item.filename.endswith("/none"):
            new.writestr(item, old.read(item))
    for name, data in files.items():
        new.writestr(name, data)
with zipfile.ZipFile(out) as z:
    assert z.testzip() is None
    names = z.namelist()
    assert len(names) == len(set(names))
    info, *inners = (plistlib.loads(z.read(part + "Info.plist")) for part in (APP, WIDGET, SLIDE))
    for program in (APP + "Retro", WIDGET + "RetroIcons", SLIDE + "RetroSlide"):
        assert z.read(program)[:8] == b"\xcf\xfa\xed\xfe\x0c\x00\x00\x01", program + " is not an iPhone program"
    for inner in inners:
        assert inner["CFBundleIdentifier"].startswith(info["CFBundleIdentifier"] + "."), "iOS refuses a part whose ID doesn't start with the app's"
        assert (inner["CFBundleShortVersionString"], inner["CFBundleVersion"]) == (info["CFBundleShortVersionString"], info["CFBundleVersion"])
    assert inners[1]["EXAppExtensionAttributes"]["EXExtensionPointIdentifier"] == "com.apple.securecapture"
    assert sum(n.startswith(SLIDE + "art/battery-") for n in names) == 17 and SLIDE + "art/wallpaper.jpg" in names
    assert WIDGET + "Metadata.appintents/extract.actionsdata" in names, "the widget's buttons would do nothing"
    icons = json.loads(z.read(WIDGET + "layout.json"))["icons"]
    assert all(WIDGET + "icons/" + i["id"] + ".png" in names for i in icons)
    here = os.path.dirname(os.path.abspath(__file__))
    for page in ("index.html", "setup.html", "home.html"):
        assert z.read(APP + "web/" + page) == read(here, page), page + " is older than the one here"
print(os.path.basename(out), info["CFBundleShortVersionString"], len(icons), "icons,", os.path.getsize(out) // 1024, "KB")
