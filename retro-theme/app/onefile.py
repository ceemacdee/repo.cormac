"""python3 onefile.py <built.ipa> <private folder> <icons folder> <out.ipa>: puts the private pictures, every icon and the wallpaper
into the built app, so there is one thing to install.

<private folder> has AppIcon60x60@2x.png, @3x.png and art/. <icons folder> has the icon profiles made by build.mjs (2-ready, 3-try,
4-needs-shortcuts), control-centre-icon.mobileconfig and wallpaper-1170x2532.png. ids.json, if there, gives the App Store's own name
for each app, or several where apps share a name: {"BOM Weather": "au.gov.bom.metview", "Piano": ["one", "two"]}."""
import json, os, plistlib, sys, uuid, zipfile
from urllib.parse import quote, unquote

built, private, icons, out = sys.argv[1:5]
APP = "Payload/Retro.app/"
read = lambda *p: open(os.path.join(*p), "rb").read()
now = {a["url"]: a["now"] for p in json.loads(read(os.path.dirname(os.path.abspath(__file__)), "..", "apps.json"))["pages"] for a in p["apps"] if a.get("url")}
ids = json.loads(read(icons, "ids.json")) if os.path.exists(os.path.join(icons, "ids.json")) else {}


def through(clip, name, url=None):
    """An icon whose link isn't certain goes through the app, which tries everything it knows."""
    found = ids.get(name, [])
    parts = [("url", url), *(("id", i) for i in ([found] if isinstance(found, str) else found)), ("shortcut", "Open " + name)]
    return dict(clip, URL="ios6theme://open?" + "&".join("%s=%s" % (k, quote(v, safe="")) for k, v in parts if v))


clips = []
for name in ("2-ready", "3-try", "4-needs-shortcuts", "control-centre-icon"):
    for clip in plistlib.loads(read(icons, name + ".mobileconfig"))["PayloadContent"]:
        if name == "3-try":
            clip = through(clip, now[clip["URL"]], clip["URL"])
        elif name == "4-needs-shortcuts":
            clip = through(clip, unquote(clip["URL"].split("name=")[1]).removeprefix("Open "))
        clips.append(clip)
assert len({c["PayloadUUID"] for c in clips}) == len({c["PayloadIdentifier"] for c in clips}) == len(clips), "two icons share a name"
# The same identifier as 2-ready: installing this one takes the place of that one, instead of adding a second set.
profile = dict(PayloadType="Configuration", PayloadVersion=1, PayloadIdentifier="local.brasswork.listed", PayloadDisplayName="iOS 6 icons",
               PayloadUUID=str(uuid.uuid5(uuid.NAMESPACE_URL, "retro.theme.ios6.icons")).upper(), PayloadOrganization="iOS 6 (personal, home-made theme)",
               PayloadDescription="The iOS 6 icons. Remove this profile to remove them.", PayloadRemovalDisallowed=False, PayloadContent=clips)

with zipfile.ZipFile(built) as old, zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as new:
    for item in old.infolist():
        assert item.filename.startswith("Payload/") and ".." not in item.filename
        new.writestr(item, old.read(item))
    for name in ("AppIcon60x60@2x.png", "AppIcon60x60@3x.png"):
        new.writestr(APP + name, read(private, name))
    for name in sorted(os.listdir(os.path.join(private, "art"))):
        new.writestr(APP + "web/art/" + name, read(private, "art", name))
    new.writestr(APP + "setup/icons.mobileconfig", plistlib.dumps(profile))
    new.writestr(APP + "setup/wallpaper.png", read(icons, "wallpaper-1170x2532.png"))
with zipfile.ZipFile(out) as z:
    assert z.testzip() is None
    info, program = plistlib.loads(z.read(APP + "Info.plist")), z.read(APP + "Retro")
    assert program[:8] == b"\xcf\xfa\xed\xfe\x0c\x00\x00\x01", "not an iPhone program"
    here = os.path.dirname(os.path.abspath(__file__))
    for page in ("index.html", "setup.html"):
        assert z.read(APP + "web/" + page) == read(here, page), page + " is older than the one here"
print(os.path.basename(out), info["CFBundleShortVersionString"], len(clips), "icons,", os.path.getsize(out) // 1024, "KB; no link and no id:",
      [unquote(c["URL"].split("shortcut=")[1]) for c in clips if c["URL"].startswith("ios6theme://open") and "url=" not in c["URL"] and "&id=" not in c["URL"] and "?id=" not in c["URL"]].__len__())
