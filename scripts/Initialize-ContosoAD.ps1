<#
    Builds the organisational units and security groups Contoso Manufacturing
    needs before the January hire wave. Safe to run more than once: every object
    is checked first, so a second run reports "exists" instead of failing.
#>
Import-Module ActiveDirectory

$domainDN = (Get-ADDomain).DistinguishedName

$ous = @(
    @{ Name = 'Contoso Users';       Parent = $domainDN;                        Description = 'Employee accounts, one sub-OU per department' }
    @{ Name = 'Finance';             Parent = "OU=Contoso Users,$domainDN";     Description = 'Finance department accounts' }
    @{ Name = 'Sales';               Parent = "OU=Contoso Users,$domainDN";     Description = 'Sales department accounts' }
    @{ Name = 'Operations';          Parent = "OU=Contoso Users,$domainDN";     Description = 'Plant and operations accounts' }
    @{ Name = 'IT';                  Parent = "OU=Contoso Users,$domainDN";     Description = 'IT department accounts' }
    @{ Name = 'Contoso Workstations';Parent = $domainDN;                        Description = 'Domain-joined laptops and desktops' }
    @{ Name = 'Contoso Servers';     Parent = $domainDN;                        Description = 'Member servers' }
    @{ Name = 'Contoso Groups';      Parent = $domainDN;                        Description = 'Security groups used for access' }
    @{ Name = 'Contoso Service Accounts'; Parent = $domainDN;                   Description = 'Non-human accounts, one owner each' }
)

foreach ($ou in $ous) {
    $dn = "OU=$($ou.Name),$($ou.Parent)"
    if (Get-ADOrganizationalUnit -Filter "DistinguishedName -eq '$dn'" -ErrorAction SilentlyContinue) {
        Write-Host ("exists  {0}" -f $dn)
    }
    else {
        New-ADOrganizationalUnit -Name $ou.Name -Path $ou.Parent -Description $ou.Description `
            -ProtectedFromAccidentalDeletion $true
        Write-Host ("created {0}" -f $dn)
    }
}

# One global group per department, plus the two groups the helpdesk work depends on.
$groupsDN = "OU=Contoso Groups,$domainDN"
$groups = @(
    @{ Name = 'GG-Finance';    Description = 'Finance department members' }
    @{ Name = 'GG-Sales';      Description = 'Sales department members' }
    @{ Name = 'GG-Operations'; Description = 'Operations department members' }
    @{ Name = 'GG-IT';         Description = 'IT department members' }
    @{ Name = 'GG-Helpdesk';   Description = 'Service desk: password resets and unlocks only' }
    @{ Name = 'GG-VPN';        Description = 'Users allowed to connect to the VPN' }
)

foreach ($group in $groups) {
    if (Get-ADGroup -Filter "Name -eq '$($group.Name)'" -ErrorAction SilentlyContinue) {
        Write-Host ("exists  {0}" -f $group.Name)
    }
    else {
        New-ADGroup -Name $group.Name -GroupScope Global -GroupCategory Security `
            -Path $groupsDN -Description $group.Description
        Write-Host ("created {0}" -f $group.Name)
    }
}

Write-Host ''
Write-Host 'Structure now in place:'
Get-ADOrganizationalUnit -Filter * | Sort-Object DistinguishedName |
    Format-Table Name, DistinguishedName -AutoSize
Get-ADGroup -Filter * -SearchBase $groupsDN | Sort-Object Name |
    Format-Table Name, GroupScope, Description -AutoSize
