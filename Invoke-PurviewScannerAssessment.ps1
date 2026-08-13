Write-Host ""
Write-Host "========================================"
Write-Host " Purview Scanner Assessment Toolkit"
Write-Host "========================================"
Write-Host ""

Write-Host "Step 1 - Export Activity Explorer data..."
.\Export-ScannerFileDiscovered.ps1

Write-Host ""
Write-Host "Step 2 - Translate SIT IDs..."
.\Add-SITNames.ps1

Write-Host ""
Write-Host "Step 3 - Generate repository reports..."
.\Split-ScannerResults-Friendly.ps1

Write-Host ""
Write-Host "========================================"
Write-Host " Assessment Complete"
Write-Host "========================================"
Write-Host ""
Write-Host "Review reports in:"
Write-Host "C:\PurviewReports\RepositoryReports-Friendly"