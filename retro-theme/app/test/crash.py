"""python3 crash.py <file.ips>: the few lines of an iPhone crash report that say what went wrong."""
import json, sys

head, body = open(sys.argv[1]).read().split("\n", 1)
body = json.loads(body); images = body.get("usedImages", [])
print("WHY", json.dumps({k: body.get(k) for k in ("exception", "termination", "asi", "lastExceptionBacktrace") if body.get(k) and k != "lastExceptionBacktrace"})[:900])
frames = lambda fs: [print("   ", images[f["imageIndex"]].get("name", "?") if f.get("imageIndex", -1) < len(images) else "?", f.get("symbol", hex(f.get("imageOffset", 0))), f.get("sourceFile", ""), f.get("sourceLine", "")) for f in fs[:22]]
if body.get("lastExceptionBacktrace"): print("THROWN AT"); frames(body["lastExceptionBacktrace"])
for thread in body.get("threads", []):
    if thread.get("triggered"): print("CRASHED IN", thread.get("queue", "")); frames(thread["frames"])
