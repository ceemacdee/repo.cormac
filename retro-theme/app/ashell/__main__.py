"""`python3 iOS6.pyz` in a-Shell: puts the iOS 6 screens in place, adds the `ios6` command, and opens them."""
import os, sys, zipfile

HOME = os.path.join(os.path.expanduser("~"), "Documents")
FOLDER, BIN = os.path.join(HOME, ".ios6"), os.path.join(HOME, "bin")
COMMAND = """#!/usr/bin/env python3
import os, sys
sys.path.insert(0, os.path.join(os.path.expanduser("~"), "Documents", ".ios6"))
sys.modules.pop("ios6screen", None)
import ios6screen
ios6screen.main(sys.argv[1:])
"""


def install(source):
    with zipfile.ZipFile(source) as z:
        for name in z.namelist():
            if name.endswith("/") or name == "__main__.py":
                continue
            if name.startswith("/") or ".." in name.split("/"):
                raise ValueError("unexpected file in the download: " + name)
            to = os.path.join(FOLDER, *name.split("/"))
            os.makedirs(os.path.dirname(to), exist_ok=True)
            with open(to, "wb") as f:
                f.write(z.read(name))
    os.makedirs(BIN, exist_ok=True)
    command = os.path.join(BIN, "ios6")
    with open(command, "w") as f:
        f.write(COMMAND)
    os.chmod(command, 0o755)


install(os.path.dirname(os.path.abspath(__file__)))
print("Installed. From now on, type ios6 or use the Home Screen icon.")
sys.path.insert(0, FOLDER)
sys.modules.pop("ios6screen", None)
import ios6screen
ios6screen.main(sys.argv[1:])
