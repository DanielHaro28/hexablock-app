"""The shared documents and the contract must be identical in both repos (D-23, D-72), and the API's copies of
the levels (D-61), the economy configuration and the shop catalog (RN-TND-02) bundled in the app must be identical
to the app's.

Usage: python3 -I check_shared.py <hexablock-app root> <hexablock-api root>

Exits with 1 if a shared file differs or is missing in one of the repos.
"""
import pathlib
import sys

SHARED = [
    "docs/adr/ADR-001-tech-stack.md",
    "docs/architecture/ARQ-00-SISTEMA.md",
    "docs/security/SECURITY-BASELINE.md",
    "docs/requirements/01-GLOSARIO.md",
    "docs/requirements/02-RN-NIVELES.md",
    "docs/requirements/02-RN-CUENTA-PROGRESO-RANKING.md",
    "docs/requirements/02-RN-ECONOMIA.md",
    "docs/requirements/02-RN-TIENDA.md",
    "docs/ai/APPROVED-TOOLS.md",
]
CONTRACT_DIR = "docs/contracts"
# (folder in hexablock-app, folder in hexablock-api): the API publishes this copy when it is deployed (D-61).
COPIED_DIRS = [
    ("app/assets/levels", "prisma/seed/levels"),
    ("app/assets/economy", "prisma/seed/economy"),
    ("app/assets/shop", "prisma/seed/shop"),
]


def main(app, api):
    app, api = pathlib.Path(app), pathlib.Path(api)
    files = list(SHARED)
    for root in (app, api):
        base = root / CONTRACT_DIR
        files += [str(p.relative_to(root)) for p in base.rglob("*") if p.is_file()]
    pairs = [(app / rel, api / rel, rel) for rel in sorted(set(files))]
    for app_dir, api_dir in COPIED_DIRS:
        names = set()
        for base in (app / app_dir, api / api_dir):
            if base.is_dir():
                names |= {p.relative_to(base).as_posix() for p in base.rglob("*") if p.is_file()}
        if not names:
            names = {"."}  # neither folder exists: report it instead of passing silently
        pairs += [(app / app_dir / n, api / api_dir / n, f"{api_dir}/{n}") for n in sorted(names)]
    errors = []
    for a, b, rel in pairs:
        # A link is never followed: in a cloned branch it could point to any file of the runner.
        if a.is_symlink() or b.is_symlink():
            errors.append(f"symbolic link, not a file: {rel}")
        elif not a.exists() or not b.exists() or not a.is_file() or not b.is_file():
            errors.append(f"missing in {'hexablock-app' if not a.is_file() else 'hexablock-api'}: {rel}")
        elif a.read_bytes() != b.read_bytes():
            errors.append(f"differs: {rel}")
    for e in errors:
        print(e)
    if errors:
        return 1
    print(f"OK: {len(pairs)} shared files identical")
    return 0


if __name__ == "__main__":
    sys.exit(main(*sys.argv[1:3]))
