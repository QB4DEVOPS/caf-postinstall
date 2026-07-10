#!/usr/bin/env python3
"""Patch GitLab runner config.toml for local CAF labs."""
from __future__ import annotations

import os
import re
import sys
from pathlib import Path

CONFIG = Path("/srv/gitlab/config/config.toml")


def main() -> int:
    hostname = os.environ.get("CAF_HOSTNAME", "").strip()
    ip = os.environ.get("CAF_IP", "").strip()
    if not hostname or not ip:
        print("CAF_HOSTNAME and CAF_IP required", file=sys.stderr)
        return 1
    if not CONFIG.exists():
        print(f"{CONFIG} not found — start gitlab-runner first", file=sys.stderr)
        return 1

    content = CONFIG.read_text()
    content = re.sub(r"\n    extra_hosts = \[.*\]", "", content)
    content = re.sub(
        r'pull_policy = \[.*\]',
        'pull_policy = ["if-not-present"]',
        content,
    )
    if "pull_policy" not in content:
        content = content.replace(
            "    network_mtu = 0",
            '    pull_policy = ["if-not-present"]\n    network_mtu = 0',
        )

    extra = f'    extra_hosts = ["gitlab.{hostname}:{ip}"]\n'
    if "extra_hosts" not in content:
        content = content.replace("    network_mtu = 0", extra + "    network_mtu = 0")

    CONFIG.write_text(content)
    print(f"Patched {CONFIG}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
