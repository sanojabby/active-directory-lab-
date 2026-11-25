# Step 2 — Addressing the controller, before it becomes one

![The internal adapter's IPv4 configuration: static address, no gateway, DNS pointing at itself](../screenshots/02-controller-addressing.png)

*A domain controller points DNS at itself. There is no gateway on an isolated network, and no DHCP.*

## What was configured

On `Ethernet 2`, the internal adapter:

| Setting | Value | Why |
| --- | --- | --- |
| IP address | `10.0.1.11` | static, because there is no DHCP on `az104-vnet` |
| Subnet mask | `255.255.255.0` | one flat /24 for the whole lab |
| Default gateway | *(none)* | there is nothing to route to on this network |
| Preferred DNS | `127.0.0.1` | the controller will host its own zone |

The NAT adapter keeps DHCP and keeps its VirtualBox-provided DNS. Internet resolution continues to
work through that card; internal resolution will belong to the domain controller.

## Why `127.0.0.1` and not `10.0.1.11`

Both work. Loopback is the stronger statement: it says *this machine is the DNS server*, and it
keeps working even if the internal adapter is down or its address changes. Active Directory writes
its service records through whichever DNS client configuration it finds, so pointing at loopback
avoids a chicken-and-egg problem during promotion — the machine can resolve `contoso.com` before
the zone exists, because the zone is created in the same operation.

## Why no gateway

There is exactly one subnet. A gateway on an isolated network is a lie that produces slow timeouts
whenever something tries to reach an address it cannot. The NAT card has the real default route,
and Windows picks it because it is the only one with a gateway.

## Verification

`ipconfig /all` in step 1 proves the result: the adapter is up, the address is `10.0.1.11`, DHCP is
disabled, and the DNS server is `127.0.0.1`. The NAT card still shows its DHCP lease, which is the
correct state for a machine with one foot in each network.

## Lessons learned

- **Static first, promote second.** Everything Active Directory registers — host records, SRV
  records, the LDAP endpoint list — is stamped with the address the machine holds at promotion
  time.
- **A DC should point at itself for DNS.** Pointing at the router works until the day it does not,
  and then nothing in the domain resolves.
- **No gateway on an isolated subnet.** The only default route should be the one that actually
  leads somewhere.
- **Document the adapter names.** `Ethernet` and `Ethernet 2` are indistinguishable in a screenshot
  six months later; the table above is what makes the screenshots readable.
