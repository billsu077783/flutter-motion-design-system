"""Reject preview and experimental files from the distributable package."""
from pathlib import Path
import sys

root = Path(__file__).resolve().parents[1] / "packages/fmds"
allowed = {"lib", "shaders", "test", "pubspec.yaml", "README.md", "LICENSE", "CHANGELOG.md", ".pubignore", "analysis_options.yaml"}
errors = []
for path in root.iterdir():
    if path.name not in allowed and path.name not in {".dart_tool", "build", "pubspec.lock"}:
        errors.append(str(path))
for folder in ("lib", "shaders"):
    for path in (root / folder).rglob("*"):
        if path.is_file() and any(word in path.name.lower() for word in ("preview", "demo", "experiment", "lab_")):
            errors.append(str(path))
if errors:
    sys.exit("Unexpected package contents:\n" + "\n".join(errors))
print("FMDS package source contents passed.")
