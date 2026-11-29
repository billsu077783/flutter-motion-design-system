"""Conservative Pages impact filter. Unknown paths trigger deployment."""
import sys
from pathlib import Path

def affects_pages(path):
    if path.startswith(("docs/", "packages/fmds/test/", "apps/render_lab/test/",
                        "packages/fmds/integration_test/", "apps/render_lab/integration_test/",
                        "tests/", "test/")):
        return False
    if path in {"README.md", "CHANGELOG.md", "LICENSE", "CONTRIBUTING.md",
                "packages/fmds/README.md", "packages/fmds/CHANGELOG.md",
                "packages/fmds/LICENSE", "apps/render_lab/README.md",
                ".github/workflows/fmds-pr-validation.yml",
                "tools/check_boundaries.py", "tools/check_package_contents.py",
                "tools/preflight.sh", "tools/test_pages_impact.py"}:
        return False
    return True

if __name__ == "__main__":
    paths = Path(sys.argv[1]).read_bytes().split(b"\0")
    print("deploy=" + str(any(affects_pages(p.decode("utf-8", "surrogateescape"))
                              for p in paths if p)).lower())
