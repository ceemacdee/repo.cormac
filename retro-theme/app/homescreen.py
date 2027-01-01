"""homescreen.py <private folder> <out folder>: makes the widget's own files: layout.json (every icon in order, with its name, link and
app IDs), icons/<id>.png and icons/wallpaper.jpg, the part of the wallpaper that lies behind a widget on an iPhone with a 1170x2532 screen.
<private folder> has icons/<id>.png, ids-all.json and wallpaper-1170x2532.png."""
import json, os, sys
from PIL import Image

private, out = sys.argv[1:3]
here = os.path.dirname(os.path.abspath(__file__))
pages = json.load(open(os.path.join(here, "..", "apps.json")))["pages"]
ids = json.load(open(os.path.join(private, "ids-all.json")))
apps = {p["name"]: p["apps"] for p in pages}
# The four from the Dock go at the bottom of the first page, where they were under the thumb.
rest = [a for name, group in apps.items() if name != "Dock" for a in group]
order = rest[:20] + apps["Dock"] + rest[20:]
LEFT, TOP, WIDTH, HEIGHT = 72, 201, 1026, 1662 # where iOS 27.2 puts a widget of this size on that screen, measured in a simulator

os.makedirs(os.path.join(out, "icons"), exist_ok=True)
icons = []
for a in order:
    icon = {"id": a["id"], "name": a["label"]}
    found = ids.get("Authenticator (Microsoft)" if a["now"] == "Microsoft Authenticator" else a["label"])
    if a.get("url"): icon["link"] = a["url"]
    if found: icon["apps"] = [found] if isinstance(found, str) else found
    icons.append(icon)
    Image.open(os.path.join(private, "icons", a["id"] + ".png")).convert("RGB").resize((192, 192), Image.LANCZOS).save(os.path.join(out, "icons", a["id"] + ".png"), optimize=True)
assert len({i["id"] for i in icons}) == len(icons)
json.dump({"size": 60, "names": True, "icons": icons}, open(os.path.join(out, "layout.json"), "w"), ensure_ascii=False)
wallpaper = Image.open(os.path.join(private, "wallpaper-1170x2532.png")).convert("RGB")
assert wallpaper.size == (1170, 2532)
wallpaper.crop((LEFT, TOP, LEFT + WIDTH, TOP + HEIGHT)).save(os.path.join(out, "icons", "wallpaper.jpg"), quality=95, subsampling=0)
print(len(icons), "icons,", sum("link" in i for i in icons), "with a link,", [i["name"] for i in icons if "apps" not in i], "without an ID")
