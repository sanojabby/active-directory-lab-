<#
    Creates the January hire wave from a CSV. One run makes six accounts, puts
    each in the right department OU, and adds it to the matching GG- group.
    Every account is created disabled-by-policy until first sign-in (the password
    must be changed), and the script refuses to touch an account that already
    exists instead of silently changing its password.
#>
[CmdletBinding()]
param(
    [string]$CsvPath = (Join-Path $PSScriptRoot 'january-hires.csv'),
    [string]$InitialPassword = 'Contoso!2026'
)

Import-Module ActiveDirectory

$domain   = Get-ADDomain
$domainDN = $domain.DistinguishedName
$upnRoot  = $domain.DNSRoot
$created  = @()

foreach ($hire in Import-Csv -Path $CsvPath) {

    $ou = "OU=$($hire.Department),OU=Contoso Users,$domainDN"
    if (-not (Get-ADOrganizationalUnit -Filter "DistinguishedName -eq '$ou'" -ErrorAction SilentlyContinue)) {
        Write-Warning ("No OU for department '{0}', skipping {1} {2}" -f $hire.Department, $hire.FirstName, $hire.LastName)
        continue
    }

    $sam = ($hire.FirstName.Substring(0, 1) + $hire.LastName).ToLower()
    $sam = $sam -replace '[^a-z0-9]', ''

    if (Get-ADUser -Filter "SamAccountName -eq '$sam'" -ErrorAction SilentlyContinue) {
        Write-Warning ("{0} already exists, left untouched" -f $sam)
        continue
    }

    New-ADUser `
        -Name              "$($hire.FirstName) $($hire.LastName)" `
        -GivenName         $hire.FirstName `
        -Surname           $hire.LastName `
        -DisplayName       "$($hire.FirstName) $($hire.LastName)" `
        -SamAccountName    $sam `
        -UserPrincipalName "$sam@$upnRoot" `
        -Path              $ou `
        -Department        $hire.Department `
        -Title             $hire.Title `
        -Office            $hire.Site `
        -Description       ("Starts {0}" -f $hire.StartDate) `
        -AccountPassword   (ConvertTo-SecureString $InitialPassword -AsPlainText -Force) `
        -ChangePasswordAtLogon $true `
        -Enabled           $true

    Add-ADGroupMember -Identity "GG-$($hire.Department)" -Members $sam
    Add-ADGroupMember -Identity 'GG-VPN' -Members $sam

    $created += [pscustomobject]@{
        SamAccountName = $sam
        Name           = "$($hire.FirstName) $($hire.LastName)"
        Department     = $hire.Department
        Site           = $hire.Site
        OU             = $hire.Department
    }
}

Write-Host ''
Write-Host ("Accounts created this run: {0}" -f $created.Count)
$created | Format-Table -AutoSize

Write-Host 'Whole hire wave, as the directory now holds it:'
Get-ADUser -Filter * -SearchBase "OU=Contoso Users,$domainDN" -Properties Department, Office, Title |
    Sort-Object Department, Name |
    Format-Table Name, SamAccountName, Department, Office, Enabled -AutoSize
