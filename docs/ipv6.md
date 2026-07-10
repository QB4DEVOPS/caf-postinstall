# IPv6 on the CAF Server

CAF v1.31.0 does not ship dual-stack networking or working IPv6 firewall rules for lab management. Two separate fixes are required.

> Example addresses below use [RFC 3849](https://datatracker.ietf.org/doc/html/rfc3849) (`2001:db8::/32`) and [RFC 5737](https://datatracker.ietf.org/doc/html/rfc5737) TEST-NET (`192.0.2.0/24`). Replace with your lab values in `caf.env`.

## 1. Netplan — dual-stack addressing (Step 12)

Makes the CAF VM reachable over IPv6 and able to route to lab devices.

Set in `caf.env`:

```bash
ENABLE_IPV6_NETPLAN=1
IPV6_INTERFACE=ens192
IPV6_ADDRESS=2001:db8:acad:1::54/64
IPV6_GATEWAY=2001:db8:acad:1::1
```

`install.sh` runs `scripts/configure-ipv6-netplan.py`, which idempotently updates `/etc/netplan/50-netcfg.yaml` and runs `netplan apply`. Survives reboot.

Confirm interface name with `ip link` — may not be `ens192` on every VM.

## 2. NDP firewall fix (Step 13)

Even with netplan configured, the Ansible-managed `ip6tables` rules block **NDP** (ICMPv6 neighbor discovery). Symptom: `ping6` to the gateway or lab devices fails; GitLab runner cannot SSH to IPv6-managed routers.

`install.sh` runs `scripts/fix-ipv6-ndp.sh` when `ENABLE_IPV6_NDP=1` (default). It inserts `CAF_NDP_FIX` rules and saves via `netfilter-persistent`.

Verify after install:

```bash
ping6 -c 2 2001:db8:acad:1::1
sudo ip6tables -L INPUT -n --line-numbers | head -3
```

## Required for CML / NaC IPv6 labs

When using topogen with `--mgmt-ipv6-static` or IPv6-only management, **both** netplan and NDP fixes are required before `nac-apply` can reach devices.

## Documentation example

| Setting | Example value |
|---------|---------------|
| Hostname | `caf.example.lab` |
| IPv4 | `192.0.2.54` |
| IPv6 address | `2001:db8:acad:1::54/64` |
| IPv6 gateway | `2001:db8:acad:1::1` |
