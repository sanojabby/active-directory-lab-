# Step 5 — Proving the controller is healthy

![dcdiag passing connectivity, replication, netlogons and advertising](../screenshots/05-dc-health.png)

*Four tests, four passes. This is the check to run after every change to a domain controller.*

## The tests that matter

| Test | The question it answers |
| --- | --- |
| `connectivity` | can this DC reach itself and its own LDAP/RPC endpoints? |
| `replications` | is the replication topology intact? (On one DC: trivially yes.) |
| `netlogons` | can a machine account authenticate? This is what a join depends on. |
| `advertising` | does the DC advertise itself in the domain's SRV records? |

`netlogons` and `advertising` are the two that catch real faults. A controller can answer
`Get-ADDomain` and still fail `netlogons`, which is precisely the state that produces "the request
is not supported" on a client join — a lesson that arrived two steps later, the hard way.

## The DNS test, and why it was not used here

`dcdiag /test:dns` is the more thorough check, and it hung. The reason is structural: the DNS test
tries to resolve external names through the configured forwarders, and this controller's other
adapter sits behind VirtualBox NAT, which does not answer every probe the test sends. The test
sat at *"DNS Tests are running and not hung"* until it was cancelled.

That is a lab artefact, not a domain fault. The DNS questions that actually matter were answered
directly and are worth recording because they are the ones a join depends on:

```powershell
Get-DnsServerResourceRecord -ZoneName contoso.com -Name '@' -RRType A
Get-DnsServerResourceRecord -ZoneName contoso.com -Name '@' -RRType SOA
Resolve-DnsName _ldap._tcp.dc._msdcs.contoso.com -Type SRV
```

## What the zone looked like, and what had to be cleaned up

At this point the zone contained **two** A records for the controller's name — the internal
`10.0.1.11` and the NAT `10.0.2.15` — because Windows registers every address of every adapter in
DNS by default. Clients that pick the NAT address get a machine they cannot reach.

The fix, applied in step 8 when it broke the join, was to stop the NAT adapter registering itself:

```powershell
Set-DnsClient -InterfaceAlias 'Ethernet' -RegisterThisConnectionsAddress $false
Get-DnsServerResourceRecord -ZoneName contoso.com -Name <hostname> -RRType A |
    Remove-DnsServerResourceRecord -ZoneName contoso.com -Force
ipconfig /registerdns
```

![DNS Manager showing the contoso.com zone with one record per machine](../screenshots/05-dns-manager.png)

*The zone after the cleanup: `win-rr3bn3d2pt` at `10.0.1.11`, `jabby` at `10.0.1.20`, the usual
`_msdcs`/`_sites`/`_tcp`/`_udp` folders, and no NAT address anywhere. The missing record is the
fix — a zone a client can trust has exactly one address per machine.*

Recording it here because the symptom appears at the client, and the cause is on the server.

## Lessons learned

- **`dcdiag` is cheap; run it after every change.** Four tests take a few seconds and answer the
  questions that matter.
- **`/test:dns` can hang through NAT.** Not every red result is a real fault; know which tests
  depend on the internet.
- **Multi-homed domain controllers pollute their own zone.** Every adapter registers unless told
  otherwise, and the unreachable one is the one clients seem to pick.
- **DNS is the domain.** If SRV records are missing or point somewhere unreachable, everything else
  looks broken — LDAP, Kerberos, joins — while the controller itself is perfectly healthy.
