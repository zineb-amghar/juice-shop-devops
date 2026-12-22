param(
    [string]$Image = "localhost/juice-shop:devsecops-v2",
    [string]$OutDir = "reports"
)

if (-not (Test-Path $OutDir)) {
    New-Item -ItemType Directory -Path $OutDir -Force | Out-Null
}

$OutputFile = Join-Path $OutDir "grype-image.json"

Write-Host "Exécution de Grype sur $Image..." -ForegroundColor Cyan
grype $Image -o json | Set-Content -Path $OutputFile -Encoding UTF8

if ($LASTEXITCODE -eq 0) {
    Write-Host "Rapport Grype généré : $OutputFile" -ForegroundColor Green
} else {
    Write-Host "Erreur lors de l'exécution de Grype (code: $LASTEXITCODE)." -ForegroundColor Red
    exit $LASTEXITCODE
}
