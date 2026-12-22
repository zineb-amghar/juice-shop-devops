
param(
    [string]$Image = "localhost/juice-shop:devsecops-v2",
    [switch]$AutoApprove
)

$ErrorActionPreference = "Stop"

$RepoRoot = Split-Path -Parent $PSScriptRoot
$TerraformDir = Join-Path $RepoRoot "terraform-kind"

Write-Host "===================================="
Write-Host "        JUICE SHOP CLEANUP"
Write-Host "===================================="

Push-Location $TerraformDir

try {
    if ($AutoApprove) {
        terraform destroy -auto-approve "-var=image=$Image"
    }
    else {
        terraform destroy "-var=image=$Image"
    }

    if ($LASTEXITCODE -ne 0) {
        throw "Terraform destroy failed."
    }
}
finally {
    Pop-Location
}

Write-Host "`nCleanup completed successfully."
Write-Host "The Kubernetes resources managed by Terraform were removed."
Write-Host "The Kind cluster and Podman machine were not deleted."
