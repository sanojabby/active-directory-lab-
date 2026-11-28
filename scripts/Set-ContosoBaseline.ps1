<#
    Applies the two things the audit actually asked for: a password standard
    people cannot ignore, and a screen that locks itself.
    The domain password policy lives on the domain object; the lock timeout and
    the logon notice live in a GPO linked to the workstation OU.
#>
Import-Module ActiveDirectory
Import-Module GroupPolicy

$domain  = Get-ADDomain
$gpoName = 'Contoso Workstation Baseline'

# --- Domain-wide password and lockout policy -------------------------------
Set-ADDefaultDomainPasswordPolicy -Identity $domain.DNSRoot `
    -MinPasswordLength 12 `
    -ComplexityEnabled $true `
    -MaxPasswordAge '90.00:00:00' `
    -MinPasswordAge '1.00:00:00' `
    -LockoutThreshold 5 `
    -LockoutDuration '00:15:00' `
    -LockoutObservationWindow '00:15:00'

Get-ADDefaultDomainPasswordPolicy |
    Format-List ComplexityEnabled, MinPasswordLength, MaxPasswordAge, LockoutThreshold, LockoutDuration

# --- Workstation baseline GPO ---------------------------------------------
if (Get-GPO -Name $gpoName -ErrorAction SilentlyContinue) {
    Write-Host ("GPO '{0}' already exists" -f $gpoName)
}
else {
    New-GPO -Name $gpoName -Comment 'Lock after 15 idle minutes; logon notice' | Out-Null
    Write-Host ("created GPO '{0}'" -f $gpoName)
}

$key = 'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System'
Set-GPRegistryValue -Name $gpoName -Key $key -ValueName 'InactivityTimeoutSecs' -Type DWord  -Value 900 | Out-Null
Set-GPRegistryValue -Name $gpoName -Key $key -ValueName 'LegalNoticeCaption'     -Type String -Value 'Contoso Manufacturing Ltd' | Out-Null
Set-GPRegistryValue -Name $gpoName -Key $key -ValueName 'LegalNoticeText'        -Type String -Value 'Authorised users only. Activity on this device is logged.' | Out-Null

$target = "OU=Contoso Workstations,$($domain.DistinguishedName)"
$links  = (Get-GPInheritance -Target $target).GpoLinks
if ($links.DisplayName -notcontains $gpoName) {
    New-GPLink -Name $gpoName -Target $target -LinkEnabled Yes | Out-Null
    Write-Host ("linked '{0}' to {1}" -f $gpoName, $target)
}

Get-GPO -Name $gpoName | Format-List DisplayName, Id, GpoStatus, ModificationTime
Get-GPInheritance -Target $target |
    Select-Object -ExpandProperty GpoLinks |
    Format-Table DisplayName, Enabled, Enforced -AutoSize
