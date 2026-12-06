"""Guard frozen optics by exact Git blob SHA-1 against the accepted revision.

The expected digest is committed data, never refreshed by CI.
"""
from pathlib import Path
import hashlib
import sys

root = Path(__file__).resolve().parents[1]
expected = {
    "packages/fmds/shaders/component_glass.frag": "f97ff0f238bf018fb376727d47c23849ed588aba",
    "packages/fmds/lib/src/glass_material.dart": "478b68d95ae41fa3b60ccca222365774679f5177",
}
for name, digest in expected.items():
    data = (root / name).read_bytes()
    actual = hashlib.sha1(b'blob ' + str(len(data)).encode() + b'\0' + data).hexdigest()
    if actual != digest:
        sys.exit(f"Frozen glass optical source changed: {name}: {actual}")
print("Frozen glass optical sources verified.")
