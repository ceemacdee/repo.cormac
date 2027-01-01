"""python3 pack.py <art folder or -> <out.pyz>: one file for a-Shell holding the program, the page and the pictures."""
import os, sys, zipfile

here = os.path.dirname(os.path.abspath(__file__))
art, out = sys.argv[1:3]
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
    for name in ("__main__.py", "ios6screen.py"):
        z.write(os.path.join(here, name), name)
    z.write(os.path.join(here, "..", "index.html"), "web/index.html")
    if art != "-":
        for name in sorted(os.listdir(art)):
            z.write(os.path.join(art, name), "web/art/" + name)
print(out, os.path.getsize(out) // 1024, "KB")
