"""Check Dart import/export/part boundaries before Flutter validation."""
from pathlib import Path
import re
import sys

root = Path(__file__).resolve().parents[1]
core = root / "packages/fmds"
gallery = root / "apps/render_lab"
errors = []
for project in (core, gallery):
    for folder in ("lib", "test", "tool"):
        for path in (project / folder).rglob("*.dart"):
            for uri in re.findall(r"""(?:import|export|part)\s+['"]([^'"]+)['"]""", path.read_text()):
                if uri.startswith("dart:"):
                    continue
                if uri.startswith("package:"):
                    name, _, relative = uri[8:].partition("/")
                    if name == "fmds_render_lab" and project == core:
                        errors.append(f"{path}: core depends on gallery: {uri}")
                    if name == "fmds" and project == gallery and relative != "fmds.dart":
                        errors.append(f"{path}: gallery bypasses public API: {uri}")
                    target = {"fmds": core, "fmds_render_lab": gallery}.get(name)
                    if target and not (target / "lib" / relative).is_file():
                        errors.append(f"{path}: missing {uri}")
                elif ":" not in uri:
                    target = (path.parent / uri).resolve()
                    if not target.is_file() or not target.is_relative_to(project):
                        errors.append(f"{path}: missing or cross-project relative URI {uri}")
if errors:
    sys.exit("\n".join(errors))
print("FMDS import boundaries passed.")
