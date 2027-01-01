"""python3 layout.py <device data folder> show | swap: the Home Screen's own list of icons.

swap puts the test icon "Direct" in the place of Contacts and drops Contacts from the list, to see whether iOS keeps it that way."""
import glob, os, plistlib, sys

data, what = sys.argv[1:3]; OLD = "com.apple.MobileAddressBook"
titles = {os.path.basename(f)[:-8]: plistlib.load(open(f + "/Info.plist", "rb")).get("Title") for f in glob.glob(data + "/Library/WebClips/*.webclip")}
direct = next((k for k, v in titles.items() if v == "Direct"), None)

def short(x):
    if isinstance(x, dict): return {k: short(v) for k, v in x.items()}
    if isinstance(x, list): return [short(v) for v in x]
    return f"<{len(x)} bytes>" if isinstance(x, bytes) else x

def holds(x, name): return name in x if isinstance(x, str) else any(holds(v, name) for v in (x.values() if isinstance(x, dict) else x)) if isinstance(x, (dict, list)) else False

def swap(x, put):
    """Contacts becomes what Direct's own entry is, and Direct's own entry goes."""
    if isinstance(x, list): return [put if isinstance(v, (str, dict)) and not isinstance(v, list) and is_icon(v, OLD) else swap(v, put) for v in x if not is_icon(v, direct)]
    if isinstance(x, dict): return {k: swap(v, put) for k, v in x.items()}
    return x

def is_icon(v, name):
    if isinstance(v, str): return v == name or v.endswith(name)
    return isinstance(v, dict) and not any(isinstance(w, list) for w in v.values()) and holds(v, name)

def entry(x):
    if isinstance(x, list):
        for v in x:
            if is_icon(v, direct): return v
            if (e := entry(v)) is not None: return e
    if isinstance(x, dict):
        for v in x.values():
            if (e := entry(v)) is not None: return e

print("LAYOUT clips", titles)
for f in sorted(glob.glob(data + "/Library/SpringBoard/*State*.plist")):
    p = plistlib.load(open(f, "rb")); name = os.path.basename(f)
    if what == "swap" and (e := entry(p)) is not None:
        plistlib.dump(swap(p, e), open(f, "wb"), fmt=plistlib.FMT_BINARY); print("LAYOUT swapped in", name, "with", short(e)); continue
    print("LAYOUT", name, "Contacts" if holds(p, OLD) else "no Contacts", "Direct" if direct and holds(p, direct) else "no Direct")
    print("LAYOUT   ", str(short(p))[:6000])
print("LAYOUT files", sorted(os.listdir(data + "/Library/SpringBoard")))
