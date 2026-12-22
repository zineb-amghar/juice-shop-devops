param(
    [string]$Image = "localhost/juice-shop:devsecops-v2",
    [string]$OutDir = "reports"
)

if (-not (Get-Command dockle -ErrorAction SilentlyContinue)) {
    Write-Host "Erreur : Dockle n'est pas installé ou absent du PATH." -ForegroundColor Red
    exit 1
}

if (-not (Test-Path $OutDir)) {
    New-Item -ItemType Directory -Path $OutDir -Force | Out-Null
}

$OutputFile = Join-Path $OutDir "dockle-image.json"

Write-Host "Exécution de Dockle sur $Image..." -ForegroundColor Cyan
dockle --format json --output $OutputFile $Image

if ($LASTEXITCODE -eq 0) {
    Write-Host "Rapport Dockle généré : $OutputFile" -ForegroundColor Green
} else {
    Write-Host "Dockle a terminé avec des alertes ou une erreur (code: $LASTEXITCODE)." -ForegroundColor Yellow
    exit $LASTEXITCODE
}
