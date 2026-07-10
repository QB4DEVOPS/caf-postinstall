#!/usr/bin/env python3
"""Ensure platdocs compose has restart: always."""
from pathlib import Path

CANDIDATES = (
    Path("/opt/caf/platdocs/docker/docker-compose.yml"),
    Path("/opt/caf/platdocs/docker-compose.yml"),
)


def patch(path: Path) -> bool:
    if not path.exists():
        return False
    text = path.read_text()
    if "restart: always" in text or "restart: \"always\"" in text:
        print(f"  {path}: restart policy already set")
        return False
    needle = "    container_name: platdocs\n"
    if needle not in text:
        print(f"  {path}: platdocs container_name not found")
        return False
    path.write_text(text.replace(needle, needle + "    restart: always\n"))
    print(f"  {path}: added restart: always")
    return True


def main() -> None:
    for path in CANDIDATES:
        patch(path)


if __name__ == "__main__":
    main()
