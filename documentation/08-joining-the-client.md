# Step 8 — Joining the client, and the four things that stopped it

![The domain join succeeding: "Welcome to the contoso.com domain"](../screenshots/08-client-join.png)

*After four failed attempts, the join that worked. The screenshot is the receipt, not the tutorial.*

![The joined machine answering for itself: domain contoso.com, DC at 10.0.1.11](../screenshots/08-client-membership.png)

*`PartOfDomain: True` and the domain controller found by `nltest` — the proof that is worth more
than the wizard's success message.*

## The intent

Point the client's DNS at the domain controller, join `contoso.com`, put the computer account in
`OU=Contoso Workstations` so the baseline GPO from step 9 lands on it, and prove the membership from
inside the machine:

```powershell
$c = New-Object System.Management.Automation.PSCredential(
    'CONTOSO\Administrator',
    (ConvertTo-SecureString '<password>' -AsPlainText -Force))

Add-Computer -DomainName contoso.com -Credential $c `
    -OUPath 'OU=Contoso Workstations,DC=contoso,DC=com' -Force
```

That command failed four times before it worked. Every failure looked the same on screen —
**"The request is not supported"** — and none of them was what the error text suggested.

## Failure 1 — Windows 11 Home cannot join a domain

`Add-Computer` returned `0x32`, and the domain join log named the real cause:

```
NetpDoDomainJoin: SKU: Windows 11 Home
```

Home edition has no domain join at all. No amount of DNS, firewall or credential work fixes it. The
client was switched to Pro with an edition-upgrade key and rebooted; the edition change takes about
ten minutes and reboots twice.

**How to catch it early:** `winver`, or `(Get-CimInstance Win32_OperatingSystem).Caption`. One line,
before anything else.

## Failure 2 — the internal network had no address

VirtualBox's internal network is a switch. It does not run DHCP. The client's lab adapter had no
IPv4 address, so every DNS query left through the NAT card, and `contoso.com` resolved to
Microsoft's public web servers — which answer, and have nothing to do with this domain.

```powershell
New-NetIPAddress -InterfaceAlias 'Ethernet 2' -IPAddress 10.0.1.20 -PrefixLength 24
Set-DnsClientServerAddress -InterfaceAlias 'Ethernet','Ethernet 2' -ServerAddresses 10.0.1.11
```

Setting DNS on **both** adapters matters: Windows queries them in interface-metric order, and the
NAT card has the lower metric because it owns the default route.

## Failure 3 — the controller advertised an address the client could not reach

The domain controller is multi-homed. It registered both `10.0.1.11` and its NAT address
`10.0.2.15` in its own zone, and the client picked the NAT one — visible only to the host, so LDAP
and SMB went nowhere. The fix is on the server:

```powershell
Set-DnsClient -InterfaceAlias 'Ethernet' -RegisterThisConnectionsAddress $false
Get-DnsServerResourceRecord -ZoneName contoso.com -Name <hostname> -RRType A |
    Remove-DnsServerResourceRecord -ZoneName contoso.com -Force
ipconfig /registerdns
```

## Failure 4 — the lab network was classified as Public

Windows identified the internal network as *Unidentified* and applied the **Public** firewall
profile, which blocks SMB on 445. A domain join needs SMB. `Test-NetConnection 10.0.1.11 -Port 445`
answered the question in ten seconds; before that, the error text said "not supported" and meant
"blocked".

```powershell
Set-NetConnectionProfile -InterfaceAlias 'Ethernet 2' -NetworkCategory Private
Enable-NetFirewallRule -DisplayGroup 'File and Printer Sharing'
```

## What worked

After the edition change, the static address, the DNS cleanup and the firewall profile, the same
`Add-Computer` command returned *"Welcome to the contoso.com domain"* and asked for a restart.

## Verification, from the client

```powershell
(Get-CimInstance Win32_ComputerSystem) | Format-List Name,Domain,PartOfDomain
nltest /dsgetdc:contoso.com
```

```
Name        : JABBY
Domain      : contoso.com
PartOfDomain: True

DC: \\WIN-RR3BNG3D2PT.contoso.com
Address: \\10.0.1.11
...
The command completed successfully
```

`nltest` lists the flags of the controller it found: `PDC GC DS LDAP KDC TIMESERV WRITABLE
DNS_DC...`. That is the client naming a specific domain controller by IP, which is what a domain
join actually buys.

## Lessons learned

- **"The request is not supported" is not a diagnosis.** It means "one of five prerequisites is
  missing". Read `C:\Windows\Debug\NetSetup.LOG`; it names the reason.
- **Check the edition first.** Windows 11 Home cannot join a domain, and the wizard will not say so.
- **A switch is not a DHCP server.** VirtualBox internal networks have no addressing service; static
  addresses are part of the design, not a workaround.
- **Multi-homed DCs poison their own DNS.** Disable registration on every adapter that is not the
  domain network.
- **An "Unidentified network" is treated as hostile, correctly.** Set the profile to Private on a
  lab switch; it is one command and it explains a whole class of "nothing works" failures.
- **Prove membership from the member.** `PartOfDomain: True` and a successful `nltest` are worth
  more than any success dialog.
