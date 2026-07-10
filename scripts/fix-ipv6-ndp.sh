#!/bin/bash
# Make IPv6 NDP ip6tables rules persistent across reboots.
set -eu

MARKER="CAF_NDP_FIX"

if [[ $EUID -ne 0 ]]; then
  echo "Run as root: sudo $0" >&2
  exit 1
fi

if ip6tables -C INPUT -p ipv6-icmp -m comment --comment "$MARKER" -j ACCEPT 2>/dev/null; then
  echo "NDP rules already active"
else
  ip6tables -I INPUT 1 -p ipv6-icmp -m comment --comment "$MARKER" -j ACCEPT
  ip6tables -I OUTPUT 1 -p ipv6-icmp -m comment --comment "$MARKER" -j ACCEPT
  echo "Applied runtime NDP rules"
fi

netfilter-persistent save
echo "Saved to /etc/iptables/rules.v6"
