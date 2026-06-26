# 1) Nastav politiky v registru pro TPM + PIN (OS disky)
$base = 'HKLM:\SOFTWARE\Policies\Microsoft\FVE'
New-Item -Path $base -Force | Out-Null
New-ItemProperty -Path $base -Name UseTPM                              -PropertyType DWord -Value 1 -Force | Out-Null
New-ItemProperty -Path $base -Name UseTPMPIN                           -PropertyType DWord -Value 1 -Force | Out-Null
New-ItemProperty -Path $base -Name UseTPMKey                           -PropertyType DWord -Value 0 -Force | Out-Null
New-ItemProperty -Path $base -Name UseTPMKeyPIN                        -PropertyType DWord -Value 0 -Force | Out-Null
New-ItemProperty -Path $base -Name EnableBDEWithNoTPM                  -PropertyType DWord -Value 0 -Force | Out-Null
New-ItemProperty -Path $base -Name UseEnhancedPINs                     -PropertyType DWord -Value 1 -Force | Out-Null
New-ItemProperty -Path $base -Name OSEnablePrebootInputProtectorsOnSlates -PropertyType DWord -Value 1 -Force | Out-Null

# 2) Aplikuj policy
Start-Process -FilePath "gpupdate.exe" -ArgumentList "/force" -Wait

# 3) Odeber kolidující protectory
Start-Process -FilePath "manage-bde.exe" -ArgumentList "-protectors -delete C: -type TPM" -Wait
Start-Process -FilePath "manage-bde.exe" -ArgumentList "-protectors -delete C: -type NumericalPassword" -Wait

# 4) Přidej správný protector TPM+PIN (POZOR: vyzve tě k zadání PINu do konzole)
Start-Process -FilePath "manage-bde.exe" -ArgumentList "-protectors -add C: -tpmandpin" -Wait -NoNewWindow

# 5) Zapni BitLocker, pokud ještě není
$Status = (manage-bde -status C:) -join "`n"
if ($Status -notmatch 'Conversion Status:\s+Fully Encrypted|Percentage Encrypted:\s+100') {
    Start-Process -FilePath "manage-bde.exe" -ArgumentList "-on C:" -Wait -NoNewWindow
}

# 6) Vypiš protectory
manage-bde -protectors -get C: