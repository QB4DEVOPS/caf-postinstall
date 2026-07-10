#!/usr/bin/env python3
"""Patch MinIO and RADKit compose files for Traefik TLS backend verification."""
from __future__ import annotations

import sys
from pathlib import Path

TRANSPORT_LINE = (
    '      traefik.http.services.{service}service.loadbalancer'
    '.serversTransport: "insecure@file"\n'
)

PATCHES = (
    (
        "minio",
        (
            Path("/opt/caf/minio/docker/docker-compose.yml"),
            '      traefik.http.routers.minio.tls: "true"\n',
        ),
    ),
    (
        "radkit",
        (
            Path("/opt/caf/radkit-service/docker/docker-compose.yml"),
            '      traefik.http.routers.radkit.tls: "true"\n',
        ),
    ),
    (
        "radkit",
        (
            Path("/opt/caf/radkit/docker/docker-compose.yml"),
            '      traefik.http.routers.radkit.tls: "true"\n',
        ),
    ),
)


def patch_compose(name: str, path: Path, needle: str) -> bool:
    if not path.exists():
        return False
    text = path.read_text()
    if "serversTransport" in text:
        print(f"  {path}: already patched")
        return False
    if needle not in text:
        print(f"  {path}: tls label not found, skipped", file=sys.stderr)
        return False
    insert = needle + TRANSPORT_LINE.format(service=name)
    path.write_text(text.replace(needle, insert))
    print(f"  {path}: patched")
    return True


def main() -> int:
    changed = False
    for name, (path, needle) in PATCHES:
        if patch_compose(name, path, needle):
            changed = True
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
