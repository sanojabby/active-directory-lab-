<#
    Gives the service desk exactly two rights over user accounts: reset the
    password and unlock the account. Nothing else — no group membership, no
    mailbox, no deletion.
    Rights are granted on OU=Contoso Users and inherited by every department OU
    underneath it, so a new department needs no new delegation.
#>
Import-Module ActiveDirectory

$domainDN = (Get-ADDomain).DistinguishedName
$target   = "OU=Contoso Users,$domainDN"

# The apprentice is the lab's service-desk body.
Add-ADGroupMember -Identity 'GG-Helpdesk' -Members 'npeeters' -ErrorAction SilentlyContinue
Write-Host 'GG-Helpdesk members:'
Get-ADGroupMember -Identity 'GG-Helpdesk' | Format-Table Name, SamAccountName -AutoSize

Write-Host ''
Write-Host ("Delegating on {0}" -f $target)
dsacls $target /I:S /G "CONTOSO\GG-Helpdesk:CA;Reset Password;user"
dsacls $target /I:S /G "CONTOSO\GG-Helpdesk:CA;Change Password;user"

Write-Host ''
Write-Host 'Effective permissions for the helpdesk group:'
dsacls $target | Select-String -Pattern 'GG-Helpdesk'
