# Remove packages (files and apk database entries) from an apk root without touching the packages that depend on them.
# `apk del` cannot do this: it also removes every dependant.
import os
import sys

root, drop = sys.argv[1], set(sys.argv[2:])
db = os.path.join(root, "lib/apk/db/installed")
keep, dirname = [], ""
for block in open(db).read().split("\n\n"):
    lines = block.strip("\n").split("\n")
    if not lines[0]:
        continue
    if not ({l[2:] for l in lines if l.startswith("P:")} & drop):
        keep.append(block.strip("\n"))
        continue
    for l in lines:
        if l.startswith("F:"):
            dirname = l[2:]
        elif l.startswith("R:"):
            path = os.path.join(root, dirname, l[2:])
            if os.path.lexists(path):
                os.remove(path)
open(db, "w").write("\n\n".join(keep) + "\n\n")
