# ============================================================
# KIOSK_VG_AALTER — push naar GitHub
# Uitvoeren vanuit deze map in PowerShell:
#   Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
#   .\push.ps1
# ============================================================

$werkMap = "C:\Users\gwennv\OneDrive - WINSOL\_Gwenn\DOCS\AI\VG_KIOSK"
Set-Location $werkMap

# ---- Wijzigingen tonen ----
Write-Host "`nHuidige status:" -ForegroundColor Cyan
git add -A
git status

# ---- Bevestiging ----
$bevestiging = Read-Host "`nBovenstaande wijzigingen pushen naar GitHub? (j/n)"
if ($bevestiging -ne "j") {
    Write-Host "Geannuleerd." -ForegroundColor Yellow
    exit
}

# ---- Commit en push ----
$bericht = Read-Host "Commit-bericht (enter = 'Update kiosk')"
if (-not $bericht) { $bericht = "Update kiosk" }

git commit -m $bericht
git push origin HEAD:main

Write-Host "`nKlaar! Pagina live op:" -ForegroundColor Green
Write-Host "https://winsol-belgie.github.io/KIOSK_VG_AALTER/" -ForegroundColor Green
