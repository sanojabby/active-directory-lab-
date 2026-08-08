# Active Directory Domain Services Automated Setup Script
Import-Module ADDSDeployment

Write-Host "Verifying Active Directory & DNS Role Installation..." -ForegroundColor Green
Get-WindowsFeature -Name AD-Domain-Services, DNS
