<#
    Read-only health check for the lab. Answers one question in one run: is this
    domain controller healthy, and does DNS agree with it?
#>
Import-Module ActiveDirectory

$dc   = Get-ADDomainController -Discover
$zone = (Get-ADDomain).DNSRoot

Write-Host '=== Domain ===' -ForegroundColor Cyan
Get-ADDomain | Format-List Name, DNSRoot, NetBIOSName, DistinguishedName,
    DomainMode, PDCEmulator, InfrastructureMaster

Write-Host '=== Replication (single DC, so "no failures" is the expected answer) ===' -ForegroundColor Cyan
repadmin /replsummary

Write-Host '=== DNS records that must exist ===' -ForegroundColor Cyan
Get-DnsServerResourceRecord -ZoneName $zone -Name '@' -RRType A |
    Format-Table HostName, RecordType, @{n='Address';e={$_.RecordData.IPv4Address}} -AutoSize
Get-DnsServerResourceRecord -ZoneName $zone -Name $dc.HostName -RRType A |
    Format-Table HostName, RecordType, @{n='Address';e={$_.RecordData.IPv4Address}} -AutoSize
Get-DnsServerResourceRecord -ZoneName $zone -Name '_ldap._tcp.dc._msdcs' -RRType Srv |
    Format-Table HostName, RecordType, @{n='Target';e={$_.RecordData.NameTarget}} -AutoSize

Write-Host '=== Accounts ===' -ForegroundColor Cyan
$users = Get-ADUser -Filter * -SearchBase "OU=Contoso Users,$((Get-ADDomain).DistinguishedName)" -Properties Department
"{0} enabled accounts under Contoso Users" -f ($users | Where-Object Enabled).Count
$users | Group-Object Department | Sort-Object Name |
    Format-Table Name, Count -AutoSize

Write-Host '=== dcdiag ===' -ForegroundColor Cyan
# The DNS test is skipped on purpose: this controller sits behind VirtualBox NAT and the
# test waits on forwarder probes that never answer. The four tests below do not.
dcdiag /test:connectivity /test:netlogons /test:advertising
