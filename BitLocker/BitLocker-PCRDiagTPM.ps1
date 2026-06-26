Write-Host "=== PCR Diagnostika TPM & BitLocker ===" -ForegroundColor Cyan

# --- 1) Získání PCR hodnot z TPM ---
Write-Host "`n[1] Načítám PCR hodnoty z TPM..." -ForegroundColor Cyan

try {
    $tpm = Get-WmiObject -Namespace "Root\CIMV2\Security\MicrosoftTpm" -Class Win32_Tpm
    $pcrValues = $tpm.GetPcrValues(0..23)

    if ($pcrValues) {
        Write-Host "PCR hodnoty:" -ForegroundColor Green
        foreach ($pcr in $pcrValues.PcrValues) {
            "{0,-5} : {1}" -f $pcr.PcrIndex, $pcr.PcrValue
        }
    } else {
        Write-Host "PCR hodnoty nelze načíst." -ForegroundColor Yellow
    }
}
catch {
    Write-Host "TPM není dostupné nebo nepodporuje čtení PCR." -ForegroundColor Red
}

# --- 2) Získání PCR profilu BitLockeru ---
Write-Host "`n[2] Zjišťuji PCR profil BitLockeru..." -ForegroundColor Cyan

$bitlocker = manage-bde -protectors -get C: 2>$null
$pcrLine = $bitlocker | Select-String "PCR Validation Profile"

if ($pcrLine) {
    $pcrProfile = ($pcrLine -replace ".*Profile:\s*", "").Trim()
    Write-Host "PCR profil BitLockeru: $pcrProfile" -ForegroundColor Green
} else {
    Write-Host "PCR profil BitLockeru nelze zjistit (možná není aktivní TPM protector)." -ForegroundColor Yellow
}

# --- 3) Doporučené PCR profily podle konfigurace ---
Write-Host "`n[3] Analýza PCR profilu..." -ForegroundColor Cyan

$recommended = @{
    "TPM-only" = "0,2,4,11"
    "TPM+SecureBoot" = "0,2,4,7,11"
    "TPM+PIN" = "0,2,4,11"
}

if ($pcrProfile) {
    Write-Host "Doporučené profily:" -ForegroundColor Green
    $recommended.GetEnumerator() | ForEach-Object {
        "{0,-18} : {1}" -f $_.Key, $_.Value
    }

    if ($recommended.Values -contains $pcrProfile) {
        Write-Host "`nPCR profil odpovídá jednomu z doporučených." -ForegroundColor Green
    } else {
        Write-Host "`nPozor: PCR profil není standardní nebo byl změněn politikou." -ForegroundColor Yellow
    }
}

Write-Host "`nDiagnostika dokončena." -ForegroundColor Cyan
