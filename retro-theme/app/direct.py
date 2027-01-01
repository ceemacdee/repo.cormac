"""python3 direct.py <icons.mobileconfig> <ids.json> <out.mobileconfig> [link]: the same icons, each naming the real app, so that
nothing else opens on the way. An app with several possible IDs, or none, can't be named and keeps the way it has."""
import json, plistlib, sys

profile, ids = plistlib.load(open(sys.argv[1], "rb")), json.load(open(sys.argv[2])); link = sys.argv[4] if len(sys.argv) > 4 else None
kept = []
for clip in profile["PayloadContent"]:
    name = "Authenticator (Microsoft)" if clip["URL"].startswith("msauth:") else clip["Label"]
    found = ids.get(name); found = [found] if isinstance(found, str) else found or []
    if clip["URL"] == "ios6theme://control" or len(found) != 1: kept.append(f"{clip['Label']} ({len(found)})"); continue
    clip["TargetApplicationBundleIdentifier"] = found[0]
    if link: clip["URL"] = link
plistlib.dump(profile, open(sys.argv[3], "wb"))
print(len(profile["PayloadContent"]) - len(kept), "name their app; unchanged:", ", ".join(kept))
