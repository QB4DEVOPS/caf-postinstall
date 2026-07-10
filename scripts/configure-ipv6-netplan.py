#!/usr/bin/env python3
"""Add IPv6 address and default route to netplan (dual-stack CAF server)."""
from __future__ import annotations

import os
import subprocess
import sys
from pathlib import Path

try:
    import yaml
except ImportError:
    print("PyYAML required: apt install python3-yaml", file=sys.stderr)
    raise SystemExit(1)

NETPLAN_FILE = Path("/etc/netplan/50-netcfg.yaml")


def main() -> int:
    if os.geteuid() != 0:
        print("Run as root", file=sys.stderr)
        return 1

    ipv6_addr = os.environ.get("IPV6_ADDRESS", "").strip()
    ipv6_gw = os.environ.get("IPV6_GATEWAY", "").strip()
    iface = os.environ.get("IPV6_INTERFACE", "ens192").strip()

    if not ipv6_addr or not ipv6_gw:
        print("Set IPV6_ADDRESS and IPV6_GATEWAY in caf.env (or skip with ENABLE_IPV6_NETPLAN=0)")
        return 0

    if not NETPLAN_FILE.exists():
        print(f"{NETPLAN_FILE} not found", file=sys.stderr)
        return 1

    config = yaml.safe_load(NETPLAN_FILE.read_text()) or {}
    eth = config.setdefault("network", {}).setdefault("ethernets", {})
    if iface not in eth:
        # Use first ethernet entry if configured name missing
        if len(eth) == 1:
            iface = next(iter(eth))
            print(f"Using netplan interface: {iface}")
        else:
            print(f"Interface {iface} not in {NETPLAN_FILE}", file=sys.stderr)
            return 1

    section = eth[iface]
    addresses = section.setdefault("addresses", [])
    routes = section.setdefault("routes", [])

    changed = False
    if ipv6_addr not in addresses:
        addresses.append(ipv6_addr)
        changed = True
        print(f"Added IPv6 address {ipv6_addr}")

    route = {"to": "default", "via": ipv6_gw}
    if not any(r.get("to") == "default" and r.get("via") == ipv6_gw for r in routes):
        routes.append(route)
        changed = True
        print(f"Added IPv6 default route via {ipv6_gw}")

    if not changed:
        print("IPv6 netplan already configured")
        return 0

    NETPLAN_FILE.write_text(yaml.dump(config, default_flow_style=False, allow_unicode=True))
    print(f"Updated {NETPLAN_FILE}")

    result = subprocess.run(["netplan", "apply"], capture_output=True, text=True)
    if result.returncode != 0:
        print(result.stderr or result.stdout, file=sys.stderr)
        return result.returncode

    print("netplan apply OK")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
